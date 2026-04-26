from __future__ import annotations

import argparse
import json
import mimetypes
import os
import queue
import shutil
import subprocess
import threading
import time
import traceback
import uuid
from dataclasses import dataclass, field
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from typing import Callable
from urllib.parse import parse_qs, unquote, urlparse


PROJECT_ROOT = Path(__file__).resolve().parents[1]
ARTICLES_ROOT = PROJECT_ROOT / "articles"
STATIC_ROOT = Path(__file__).resolve().parent / "static"
SCRIPTS_ROOT = PROJECT_ROOT / "scripts"
MAX_JOB_LOG_LINES = 300

KNOWN_FILES = [
    "metadata.json",
    "source/original.wiki",
    "source/original_lined.wiki",
    "glossary/glossary_inventory.csv",
    "glossary/glossary.md",
    "glossary/glossary_review.md",
    "translation/draft.wiki",
    "translation/edit.wiki",
    "translation/draft_alerts.md",
    "translation/translation.wiki",
    "translation/qa_checklist.md",
    "refinement/refinement_review.md",
    "refinement/refined_edit.wiki",
    "refinement/refined_translation.wiki",
]

READ_ONLY_FILES = {
    "source/original.wiki",
}


def slugify_title(title: str) -> str:
    return title.strip().replace(" ", "_")


def decode_slug(value: str) -> str:
    return unquote(value)


def article_dir_from_slug(slug: str) -> Path:
    return (ARTICLES_ROOT / slug).resolve()


def ensure_article_path(slug: str) -> Path:
    article_dir = article_dir_from_slug(slug)
    try:
        article_dir.relative_to(ARTICLES_ROOT.resolve())
    except ValueError as exc:
        raise ValueError("Invalid article path.") from exc
    if not article_dir.exists():
        raise FileNotFoundError(f"Article not found: {slug}")
    return article_dir


def resolve_article_file(slug: str, relative_path: str) -> Path:
    normalized = relative_path.replace("\\", "/")
    if normalized not in KNOWN_FILES:
        raise ValueError(f"Unsupported artifact path: {normalized}")
    article_dir = ensure_article_path(slug)
    candidate = (article_dir / normalized).resolve()
    try:
        candidate.relative_to(article_dir)
    except ValueError as exc:
        raise ValueError("Invalid file path.") from exc
    return candidate


def load_json(path: Path) -> dict:
    if not path.exists():
        return {}
    return json.loads(path.read_text(encoding="utf-8"))


def article_snapshot(slug: str) -> dict:
    article_dir = article_dir_from_slug(slug)
    metadata_path = article_dir / "metadata.json"
    metadata = load_json(metadata_path)
    fallback_title = slug.replace("_", " ")
    try:
        fallback_title = unquote(fallback_title)
    except Exception:  # noqa: BLE001
        pass
    files = []
    for relative_path in KNOWN_FILES:
        path = article_dir / relative_path
        files.append(
            {
                "path": relative_path,
                "exists": path.exists(),
                "editable": relative_path not in READ_ONLY_FILES,
                "size": path.stat().st_size if path.exists() else None,
                "updated_at": path.stat().st_mtime if path.exists() else None,
            }
        )
    return {
        "slug": slug,
        "title": metadata.get("title", fallback_title),
        "dir": str(article_dir),
        "exists": article_dir.exists(),
        "metadata": metadata,
        "files": files,
    }


def list_articles() -> list[dict]:
    if not ARTICLES_ROOT.exists():
        return []
    items = []
    for child in sorted(ARTICLES_ROOT.iterdir(), key=lambda path: path.name.lower()):
        if not child.is_dir():
            continue
        items.append(article_snapshot(child.name))
    return items


@dataclass
class Job:
    id: str
    kind: str
    title: str
    article_slug: str | None = None
    status: str = "queued"
    created_at: float = field(default_factory=time.time)
    started_at: float | None = None
    finished_at: float | None = None
    logs: list[str] = field(default_factory=list)
    error: str | None = None
    result: dict | None = None
    _lock: threading.Lock = field(default_factory=threading.Lock, repr=False)

    def append_log(self, line: str) -> None:
        with self._lock:
            self.logs.append(line.rstrip("\r\n"))
            if len(self.logs) > MAX_JOB_LOG_LINES:
                overflow = len(self.logs) - MAX_JOB_LOG_LINES
                del self.logs[:overflow]

    def to_dict(self) -> dict:
        with self._lock:
            return {
                "id": self.id,
                "kind": self.kind,
                "title": self.title,
                "article_slug": self.article_slug,
                "status": self.status,
                "created_at": self.created_at,
                "started_at": self.started_at,
                "finished_at": self.finished_at,
                "logs": list(self.logs),
                "error": self.error,
                "result": self.result,
            }


class JobManager:
    def __init__(self) -> None:
        self._jobs: dict[str, Job] = {}
        self._lock = threading.Lock()

    def create(self, kind: str, title: str, article_slug: str | None, runner: Callable[[Job], dict | None]) -> Job:
        job = Job(id=str(uuid.uuid4()), kind=kind, title=title, article_slug=article_slug)
        with self._lock:
            self._jobs[job.id] = job
        thread = threading.Thread(target=self._run, args=(job, runner), daemon=True)
        thread.start()
        return job

    def _run(self, job: Job, runner: Callable[[Job], dict | None]) -> None:
        job.status = "running"
        job.started_at = time.time()
        try:
            result = runner(job) or {}
            job.result = result
            job.status = "completed"
        except Exception as exc:  # noqa: BLE001
            job.error = str(exc)
            job.append_log(traceback.format_exc())
            job.status = "failed"
        finally:
            job.finished_at = time.time()

    def get(self, job_id: str) -> Job:
        with self._lock:
            if job_id not in self._jobs:
                raise KeyError(job_id)
            return self._jobs[job_id]

    def list(self) -> list[dict]:
        with self._lock:
            jobs = list(self._jobs.values())
        jobs.sort(key=lambda item: item.created_at, reverse=True)
        return [job.to_dict() for job in jobs]


JOB_MANAGER = JobManager()


def get_powershell_command() -> list[str]:
    pwsh = shutil.which("pwsh")
    if pwsh:
        return [pwsh, "-NoProfile", "-File"]
    powershell = shutil.which("powershell")
    if powershell:
        return [powershell, "-NoProfile", "-ExecutionPolicy", "Bypass", "-File"]
    raise RuntimeError("Neither pwsh nor powershell is available on PATH.")


def get_codex_command() -> list[str]:
    candidates = ["codex.cmd", "codex", "codex.ps1"]
    for candidate in candidates:
        resolved = shutil.which(candidate)
        if not resolved:
            continue
        suffix = Path(resolved).suffix.lower()
        if suffix == ".ps1":
            return [*get_powershell_command(), resolved]
        return [resolved]
    raise RuntimeError("codex executable was not found on PATH.")


def stream_process(
    job: Job,
    command: list[str],
    cwd: Path,
    input_text: str | None = None,
    timeout_seconds: int | None = None,
) -> int:
    job.append_log(f"$ {' '.join(command)}")
    process = subprocess.Popen(
        command,
        cwd=str(cwd),
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        stdin=subprocess.PIPE if input_text is not None else None,
        text=True,
        encoding="utf-8",
        errors="replace",
        bufsize=1,
    )

    def reader(stream, prefix: str) -> None:
        for line in iter(stream.readline, ""):
            job.append_log(f"{prefix}{line.rstrip()}")
        stream.close()

    threads = [
        threading.Thread(target=reader, args=(process.stdout, ""), daemon=True),
        threading.Thread(target=reader, args=(process.stderr, "ERR: "), daemon=True),
    ]
    for thread in threads:
        thread.start()
    if input_text is not None and process.stdin is not None:
        process.stdin.write(input_text)
        process.stdin.close()
    try:
        code = process.wait(timeout=timeout_seconds)
    except subprocess.TimeoutExpired:
        process.kill()
        code = process.wait()
        raise RuntimeError(f"Command timed out after {timeout_seconds} seconds.")
    for thread in threads:
        thread.join()
    if code != 0:
        raise RuntimeError(f"Command failed with exit code {code}.")
    return code


def run_powershell_script(job: Job, script_name: str, *args: str) -> dict:
    command = [*get_powershell_command(), str(SCRIPTS_ROOT / script_name), *args]
    stream_process(job, command, PROJECT_ROOT, timeout_seconds=120)
    return {"script": script_name}


def find_article_slug_by_title(title: str) -> str | None:
    normalized = title.strip().casefold()
    for child in ARTICLES_ROOT.iterdir():
        if not child.is_dir():
            continue
        metadata = load_json(child / "metadata.json")
        metadata_title = str(metadata.get("title", "")).strip()
        if metadata_title and metadata_title.casefold() == normalized:
            return child.name
    return None


def build_codex_prompt(task: str, slug: str) -> str:
    prompt_map = {
        "ai_glossary": (
            f"You are working in the WikiPaTrans project. "
            f"Use the wikipedia-glossary skill and follow AGENTS.md exactly. "
            f"Target article directory: articles/{slug}. "
            f"Allowed project files for this task: "
            f"AGENTS.md, "
            f".codex/skills/wikipedia-glossary/SKILL.md, "
            f".codex/skills/wikipedia-glossary/references/glossary-contract.md, "
            f"articles/{slug}/metadata.json, "
            f"articles/{slug}/source/original.wiki, "
            f"articles/{slug}/glossary/glossary_inventory.csv, "
            f"scripts/Generate-GlossaryFiles.ps1, "
            f"scripts/Test-GlossaryCoverage.ps1. "
            f"Do not inspect other article directories, translation files, refinement files, or unrelated repo-wide samples. "
            f"If the allowed files are insufficient, make a conservative article-local proposal and leave a clear note instead of broadening the search. "
            f"Do not browse repo-wide for precedent. "
            f"Tasks: "
            f"1. Inspect glossary/glossary_inventory.csv for this article. "
            f"2. Resolve every glossary row with evidence and notes. "
            f"3. Regenerate glossary/glossary.md and glossary/glossary_review.md if needed. "
            f"4. Keep human review focused only on ambiguous or high-risk title-target decisions. "
            f"5. Do not begin prose drafting. "
            f"When finished, leave the article files updated in-place and summarize unresolved rows, if any. "
            f"Prefer finishing within a small command budget. Stop once the article-local glossary state is coherent."
        ),
        "ai_draft": (
            f"You are working in the WikiPaTrans project. "
            f"Use the wikipedia-draft skill and follow AGENTS.md exactly. "
            f"Target article directory: articles/{slug}. "
            f"Tasks: "
            f"1. Confirm glossary approval is already recorded in metadata.json. "
            f"2. Work from source/original_lined.wiki and glossary outputs. "
            f"3. Produce or update translation/draft.wiki while preserving line markers. "
            f"4. Keep translation/edit.wiki as the editable review surface. "
            f"5. Record unresolved drafting issues explicitly instead of hiding them. "
            f"When finished, summarize any remaining drafting risks for human review."
        ),
        "ai_finalize": (
            f"You are working in the WikiPaTrans project. "
            f"Use the wikipedia-finalize skill and follow AGENTS.md exactly. "
            f"Target article directory: articles/{slug}. "
            f"Tasks: "
            f"1. Validate translation/edit.wiki and QA artifacts for this article. "
            f"2. Fix only project-specific finalization issues that can be corrected safely. "
            f"3. Preserve human editorial choices. "
            f"4. Stop if placeholders, marker drift, or broken wiki markup remain. "
            f"If the workspace is clean, leave it ready for scripts/Test-TranslationWorkspace.ps1 and scripts/Finalize-Translation.ps1."
        ),
        "ai_refine": (
            f"You are working in the WikiPaTrans project. "
            f"Use the wikipedia-refine skill and follow AGENTS.md exactly. "
            f"Target article directory: articles/{slug}. "
            f"Tasks: "
            f"1. Work only inside the refinement stage artifacts for this article. "
            f"2. Keep translation/translation.wiki unchanged. "
            f"3. Prepare or update refinement/refinement_review.md and refinement/refined_edit.wiki as appropriate. "
            f"4. Respect the human-approved scope of refinement work. "
            f"When finished, summarize remaining refinement risks, if any."
        ),
    }
    if task not in prompt_map:
        raise ValueError(f"Unsupported Codex task: {task}")
    return prompt_map[task]


def run_codex_task(job: Job, task: str, slug: str) -> dict:
    ensure_article_path(slug)
    output_path = PROJECT_ROOT / ".tmp_validation" / f"codex-job-{job.id}.txt"
    output_path.parent.mkdir(parents=True, exist_ok=True)
    prompt = build_codex_prompt(task, slug)
    command = [
        *get_codex_command(),
        "exec",
        "--skip-git-repo-check",
        "--full-auto",
        "--output-last-message",
        str(output_path),
        "-C",
        str(PROJECT_ROOT),
        prompt,
    ]
    stream_process(job, command, PROJECT_ROOT, timeout_seconds=180)
    last_message = output_path.read_text(encoding="utf-8") if output_path.exists() else ""
    if last_message.strip():
        job.append_log("")
        job.append_log("Codex summary:")
        for line in last_message.splitlines():
            job.append_log(line)
    return {"task": task, "summary": last_message}


def start_glossary_job(title: str) -> Callable[[Job], dict]:
    initial_slug = slugify_title(title)

    def runner(job: Job) -> dict:
        job.article_slug = initial_slug
        run_powershell_script(job, "Start-GlossaryWorkflow.ps1", "-Title", title)
        actual_slug = find_article_slug_by_title(title) or initial_slug
        job.article_slug = actual_slug
        return {"slug": actual_slug}

    return runner


def article_action_runner(slug: str, action: str) -> Callable[[Job], dict]:
    article_dir = article_dir_from_slug(slug)
    script_actions = {
        "complete_glossary": ("Complete-GlossaryWorkflow.ps1", "-ArticleDir", str(article_dir)),
        "approve_glossary": ("Approve-GlossaryReview.ps1", "-ArticleDir", str(article_dir)),
        "start_translation": ("Start-TranslationWorkflow.ps1", "-ArticleDir", str(article_dir)),
        "build_draft_alerts": ("Build-DraftAlerts.ps1", "-ArticleDir", str(article_dir)),
        "test_translation": ("Test-TranslationWorkspace.ps1", "-ArticleDir", str(article_dir)),
        "finalize_translation": ("Finalize-Translation.ps1", "-ArticleDir", str(article_dir)),
        "start_refinement": ("Start-RefinementWorkflow.ps1", "-ArticleDir", str(article_dir)),
        "approve_refinement": ("Approve-RefinementReview.ps1", "-ArticleDir", str(article_dir)),
        "test_refinement": ("Test-RefinementWorkspace.ps1", "-ArticleDir", str(article_dir)),
        "finalize_refinement": ("Finalize-Refinement.ps1", "-ArticleDir", str(article_dir)),
    }
    codex_actions = {"ai_glossary", "ai_draft", "ai_finalize", "ai_refine"}

    if action in script_actions:
        script_name, *args = script_actions[action]

        def run_script(job: Job) -> dict:
            ensure_article_path(slug)
            run_powershell_script(job, script_name, *args)
            return {"slug": slug, "action": action}

        return run_script

    if action in codex_actions:

        def run_ai(job: Job) -> dict:
            job.article_slug = slug
            result = run_codex_task(job, action, slug)
            if action == "ai_glossary":
                run_powershell_script(job, "Complete-GlossaryWorkflow.ps1", "-ArticleDir", str(article_dir_from_slug(slug)))
            result["slug"] = slug
            return result

        return run_ai

    raise ValueError(f"Unsupported action: {action}")


class AppHandler(BaseHTTPRequestHandler):
    server_version = "WikiGui/1.0"

    def do_GET(self) -> None:  # noqa: N802
        try:
            parsed = urlparse(self.path)
            path = parsed.path
            if path.startswith("/api/"):
                self.handle_api_get(path, parsed.query)
                return
            self.handle_static(path)
        except Exception as exc:  # noqa: BLE001
            self.handle_exception(exc)

    def do_POST(self) -> None:  # noqa: N802
        try:
            parsed = urlparse(self.path)
            path = parsed.path
            if not path.startswith("/api/"):
                self.send_error(HTTPStatus.NOT_FOUND)
                return
            data = self.read_json_body()
            self.handle_api_post(path, data)
        except Exception as exc:  # noqa: BLE001
            self.handle_exception(exc)

    def do_PUT(self) -> None:  # noqa: N802
        try:
            parsed = urlparse(self.path)
            path = parsed.path
            if not path.startswith("/api/"):
                self.send_error(HTTPStatus.NOT_FOUND)
                return
            data = self.read_json_body()
            self.handle_api_put(path, data)
        except Exception as exc:  # noqa: BLE001
            self.handle_exception(exc)

    def log_message(self, format: str, *args) -> None:  # noqa: A003
        return

    def read_json_body(self) -> dict:
        length = int(self.headers.get("Content-Length", "0"))
        raw = self.rfile.read(length) if length else b"{}"
        return json.loads(raw.decode("utf-8"))

    def handle_api_get(self, path: str, query: str) -> None:
        if path == "/api/articles":
            self.send_json({"articles": list_articles()})
            return
        if path == "/api/jobs":
            self.send_json({"jobs": JOB_MANAGER.list()})
            return
        if path.startswith("/api/jobs/"):
            job_id = path.split("/", 3)[3]
            self.send_json({"job": JOB_MANAGER.get(job_id).to_dict()})
            return
        if path.startswith("/api/articles/") and path.endswith("/file"):
            parts = path.strip("/").split("/")
            slug = decode_slug(parts[2])
            relative_path = parse_qs(query).get("path", [""])[0]
            if not relative_path:
                raise ValueError("File path is required.")
            normalized = unquote(relative_path).replace("\\", "/")
            file_path = resolve_article_file(slug, normalized)
            if not file_path.exists():
                raise FileNotFoundError(relative_path)
            self.send_json(
                {
                    "path": normalized,
                    "content": file_path.read_text(encoding="utf-8"),
                    "editable": normalized not in READ_ONLY_FILES,
                }
            )
            return
        if path.startswith("/api/articles/"):
            parts = path.strip("/").split("/")
            if len(parts) == 3:
                slug = decode_slug(parts[2])
                self.send_json({"article": article_snapshot(slug)})
                return
        self.send_error(HTTPStatus.NOT_FOUND)

    def handle_api_post(self, path: str, data: dict) -> None:
        if path == "/api/articles":
            title = (data.get("title") or "").strip()
            if not title:
                raise ValueError("Title is required.")
            slug = slugify_title(title)
            job = JOB_MANAGER.create(
                kind="start_glossary",
                title=f"Start glossary workflow: {title}",
                article_slug=slug,
                runner=start_glossary_job(title),
            )
            self.send_json({"job": job.to_dict()}, status=HTTPStatus.ACCEPTED)
            return
        if path.startswith("/api/articles/") and path.endswith("/actions"):
            parts = path.strip("/").split("/")
            slug = decode_slug(parts[2])
            action = data.get("action")
            if not action:
                raise ValueError("Action is required.")
            job = JOB_MANAGER.create(
                kind=action,
                title=f"{action}: {slug}",
                article_slug=slug,
                runner=article_action_runner(slug, action),
            )
            self.send_json({"job": job.to_dict()}, status=HTTPStatus.ACCEPTED)
            return
        self.send_error(HTTPStatus.NOT_FOUND)

    def handle_api_put(self, path: str, data: dict) -> None:
        if path.startswith("/api/articles/") and path.endswith("/file"):
            parts = path.strip("/").split("/")
            slug = decode_slug(parts[2])
            relative_path = data.get("path") or ""
            content = data.get("content")
            if not relative_path:
                raise ValueError("Path is required.")
            if content is None:
                raise ValueError("Content is required.")
            normalized = relative_path.replace("\\", "/")
            if normalized in READ_ONLY_FILES:
                raise ValueError(f"{normalized} is read-only.")
            file_path = resolve_article_file(slug, normalized)
            file_path.parent.mkdir(parents=True, exist_ok=True)
            file_path.write_text(content, encoding="utf-8")
            self.send_json({"saved": True, "path": normalized, "updated_at": file_path.stat().st_mtime})
            return
        self.send_error(HTTPStatus.NOT_FOUND)

    def handle_static(self, path: str) -> None:
        if path == "/":
            path = "/index.html"
        target = (STATIC_ROOT / path.lstrip("/")).resolve()
        try:
            target.relative_to(STATIC_ROOT)
        except ValueError:
            self.send_error(HTTPStatus.NOT_FOUND)
            return
        if not target.exists() or not target.is_file():
            self.send_error(HTTPStatus.NOT_FOUND)
            return
        mime_type, _ = mimetypes.guess_type(str(target))
        content = target.read_bytes()
        self.send_response(HTTPStatus.OK)
        self.send_header("Content-Type", mime_type or "application/octet-stream")
        self.send_header("Content-Length", str(len(content)))
        self.end_headers()
        self.wfile.write(content)

    def send_json(self, payload: dict, status: HTTPStatus = HTTPStatus.OK) -> None:
        content = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(content)))
        self.end_headers()
        self.wfile.write(content)

    def handle_exception(self, exc: Exception) -> None:
        if isinstance(exc, FileNotFoundError):
            self.send_json({"error": str(exc)}, status=HTTPStatus.NOT_FOUND)
            return
        if isinstance(exc, ValueError):
            self.send_json({"error": str(exc)}, status=HTTPStatus.BAD_REQUEST)
            return
        self.send_json({"error": str(exc)}, status=HTTPStatus.INTERNAL_SERVER_ERROR)


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Local browser GUI for the WikiPaTrans project.")
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=8765)
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    server = ThreadingHTTPServer((args.host, args.port), AppHandler)
    print(f"Serving GUI on http://{args.host}:{args.port}")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()


if __name__ == "__main__":
    main()

