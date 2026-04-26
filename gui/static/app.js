const state = {
  articles: [],
  selectedSlug: null,
  selectedFile: null,
  selectedArticle: null,
  pendingTitle: "",
  jobs: [],
  selectedJobId: null,
  jobPollHandle: null,
};

const articleList = document.querySelector("#article-list");
const articleForm = document.querySelector("#article-form");
const titleInput = document.querySelector("#title-input");
const createArticleButton = document.querySelector("#create-article-button");
const workspaceGrid = document.querySelector(".workspace-grid");
const toggleSidebarButton = document.querySelector("#toggle-sidebar");
const artifactsPanel = document.querySelector("#artifacts-panel");
const referenceColumn = document.querySelector("#reference-column");
const editorColumn = document.querySelector("#editor-column");
const previewColumn = document.querySelector("#preview-column");
const articleTitle = document.querySelector("#article-title");
const articleStatus = document.querySelector("#article-status");
const jobBanner = document.querySelector("#job-banner");
const jobBannerState = document.querySelector("#job-banner-state");
const jobBannerTitle = document.querySelector("#job-banner-title");
const jobBannerDetail = document.querySelector("#job-banner-detail");
const stageList = document.querySelector("#stage-list");
const progressSummary = document.querySelector("#progress-summary");
const nextStepTitle = document.querySelector("#next-step-title");
const nextStepBody = document.querySelector("#next-step-body");
const primaryAction = document.querySelector("#primary-action");
const secondaryAction = document.querySelector("#secondary-action");
const suggestedActions = document.querySelector("#suggested-actions");
const metadataStrip = document.querySelector("#metadata-strip");
const reviewRoleCopy = document.querySelector("#review-role-copy");
const reviewModeChip = document.querySelector("#review-mode-chip");
const referenceSelect = document.querySelector("#reference-select");
const referenceTitle = document.querySelector("#reference-title");
const fileSelect = document.querySelector("#file-select");
const fileEditor = document.querySelector("#file-editor");
const fileRendered = document.querySelector("#file-rendered");
const editorTitle = document.querySelector("#editor-title");
const referenceViewer = document.querySelector("#reference-viewer");
const previewSelect = document.querySelector("#preview-select");
const previewTitle = document.querySelector("#preview-title");
const previewViewer = document.querySelector("#preview-viewer");
const fileMeta = document.querySelector("#file-meta");
const saveFileButton = document.querySelector("#save-file");
const jobList = document.querySelector("#job-list");
const jobLog = document.querySelector("#job-log");
const articleTemplate = document.querySelector("#article-item-template");
const jobTemplate = document.querySelector("#job-item-template");

const ACTION_LABELS = {
  complete_glossary: "Glossary Review を生成",
  approve_glossary: "Glossary を承認する",
  start_translation: "Translation 作業面を作る",
  build_draft_alerts: "Draft alerts を更新",
  test_translation: "Translation QA を実行",
  finalize_translation: "Translation を確定",
  start_refinement: "Refinement を開始",
  approve_refinement: "Refinement を承認",
  test_refinement: "Refinement QA を実行",
  finalize_refinement: "Refinement を確定",
  ai_glossary: "Codex に glossary 判断を依頼",
  ai_draft: "Codex に draft 作成を依頼",
  ai_finalize: "Codex に finalize 前確認を依頼",
  ai_refine: "Codex に refinement 調整を依頼",
};

function slugifyTitle(title) {
  return title.trim().replaceAll(" ", "_");
}

function safeDecode(value) {
  try {
    return decodeURIComponent(value);
  } catch {
    return value;
  }
}

function articleFileMap(article) {
  return Object.fromEntries(article.files.map((file) => [file.path, file]));
}

function hasFile(article, path) {
  return Boolean(articleFileMap(article)[path]?.exists);
}

function getExistingPaths(article) {
  return article.files.filter((file) => file.exists).map((file) => file.path);
}

function getLatestJobForArticle(article, kinds = []) {
  if (!article) {
    return null;
  }
  return state.jobs.find((job) => {
    if (job.article_slug !== article.slug) {
      return false;
    }
    if (!kinds.length) {
      return true;
    }
    return kinds.includes(job.kind);
  }) || null;
}

function getReviewContext(article, path) {
  const exists = (candidate) => hasFile(article, candidate);
  const contexts = {
    "glossary/glossary_inventory.csv": {
      reference: exists("source/original.wiki") ? "source/original.wiki" : null,
      preview: exists("glossary/glossary_review.md") ? "glossary/glossary_review.md" : null,
    },
    "glossary/glossary.md": {
      reference: exists("glossary/glossary_inventory.csv") ? "glossary/glossary_inventory.csv" : null,
      preview: exists("glossary/glossary_review.md") ? "glossary/glossary_review.md" : null,
    },
    "glossary/glossary_review.md": {
      reference: exists("glossary/glossary_inventory.csv") ? "glossary/glossary_inventory.csv" : null,
      preview: exists("glossary/glossary.md") ? "glossary/glossary.md" : null,
    },
    "translation/draft.wiki": {
      reference: exists("source/original_lined.wiki") ? "source/original_lined.wiki" : "source/original.wiki",
      preview: exists("translation/edit.wiki") ? "translation/edit.wiki" : null,
    },
    "translation/edit.wiki": {
      reference: exists("source/original_lined.wiki") ? "source/original_lined.wiki" : "source/original.wiki",
      preview: exists("translation/draft.wiki") ? "translation/draft.wiki" : (exists("translation/translation.wiki") ? "translation/translation.wiki" : null),
    },
    "translation/draft_alerts.md": {
      reference: exists("translation/edit.wiki") ? "translation/edit.wiki" : null,
      preview: exists("translation/qa_checklist.md") ? "translation/qa_checklist.md" : null,
    },
    "translation/translation.wiki": {
      reference: exists("translation/edit.wiki") ? "translation/edit.wiki" : null,
      preview: exists("refinement/refined_translation.wiki") ? "refinement/refined_translation.wiki" : null,
    },
    "refinement/refinement_review.md": {
      reference: exists("translation/translation.wiki") ? "translation/translation.wiki" : null,
      preview: exists("refinement/refined_edit.wiki") ? "refinement/refined_edit.wiki" : null,
    },
    "refinement/refined_edit.wiki": {
      reference: exists("translation/translation.wiki") ? "translation/translation.wiki" : null,
      preview: exists("refinement/refined_translation.wiki") ? "refinement/refined_translation.wiki" : null,
    },
    "refinement/refined_translation.wiki": {
      reference: exists("refinement/refined_edit.wiki") ? "refinement/refined_edit.wiki" : null,
      preview: exists("translation/translation.wiki") ? "translation/translation.wiki" : null,
    },
  };

  const fallback = {
    reference: exists("source/original_lined.wiki") ? "source/original_lined.wiki" : (exists("source/original.wiki") ? "source/original.wiki" : null),
    preview: exists("translation/edit.wiki") ? "translation/edit.wiki" : null,
  };
  return contexts[path] || fallback;
}

function getReviewStation(article) {
  const metadata = article.metadata || {};
  const exists = (candidate) => hasFile(article, candidate);

  if (!exists("source/original.wiki")) {
    return {
      mode: "source-init",
      roleCopy: "記事初期化の結果を待っています。",
      main: null,
      reference: null,
      preview: null,
      referenceTitle: "Reference",
      editorTitle: "Status",
      previewTitle: "Preview",
      editable: false,
    };
  }

  if (!metadata.glossary_ready) {
    return {
      mode: "glossary-pending",
      roleCopy: "source freeze は完了しています。glossary 解決は VS Code 上の Codex セッションで行います。",
      main: exists("glossary/glossary_inventory.csv") ? "glossary/glossary_inventory.csv" : null,
      reference: exists("source/original.wiki") ? "source/original.wiki" : null,
      preview: null,
      referenceTitle: "原文",
      editorTitle: "Glossary Input",
      previewTitle: "Preview",
      editable: false,
    };
  }

  if (!metadata.glossary_review_completed) {
    return {
      mode: "glossary-review",
      roleCopy: "単語チェック資源を確認し、本文作成に進めてよいか判断する段階です。",
      main: exists("glossary/glossary_review.md") ? "glossary/glossary_review.md" : "glossary/glossary.md",
      reference: exists("glossary/glossary.md") ? "glossary/glossary.md" : null,
      preview: exists("source/original.wiki") ? "source/original.wiki" : null,
      referenceTitle: "用語一覧",
      editorTitle: "単語チェック",
      previewTitle: "Frozen Source",
      editable: false,
    };
  }

  if (!metadata.finalized) {
    return {
      mode: "translation-review",
      roleCopy: "原文と訳文を比較レビューする段階です。",
      main: exists("translation/edit.wiki") ? "translation/edit.wiki" : "translation/draft.wiki",
      reference: exists("source/original_lined.wiki") ? "source/original_lined.wiki" : "source/original.wiki",
      preview: exists("translation/draft.wiki") ? "translation/draft.wiki" : (exists("translation/draft_alerts.md") ? "translation/draft_alerts.md" : null),
      referenceTitle: "Source",
      editorTitle: "Review Surface",
      previewTitle: "Draft / Alerts",
      editable: exists("translation/edit.wiki"),
    };
  }

  if (metadata.refinement_ready && !metadata.refined_finalized) {
    return {
      mode: "refinement-review",
      roleCopy: "refinement を採用するか確認する段階です。",
      main: exists("refinement/refined_edit.wiki") ? "refinement/refined_edit.wiki" : "refinement/refinement_review.md",
      reference: exists("refinement/refinement_review.md") ? "refinement/refinement_review.md" : "translation/translation.wiki",
      preview: exists("translation/translation.wiki") ? "translation/translation.wiki" : null,
      referenceTitle: "Refinement Review",
      editorTitle: "Refined Edit",
      previewTitle: "Current Final Translation",
      editable: exists("refinement/refined_edit.wiki"),
    };
  }

  return {
    mode: "final-output",
    roleCopy: "最終成果物を確認する段階です。",
    main: exists("refinement/refined_translation.wiki") ? "refinement/refined_translation.wiki" : "translation/translation.wiki",
    reference: exists("translation/translation.wiki") ? "translation/translation.wiki" : null,
    preview: exists("source/original.wiki") ? "source/original.wiki" : null,
    referenceTitle: "Published Artifact",
    editorTitle: "Final Output",
    previewTitle: "Frozen Source",
    editable: false,
  };
}

function escapeHtml(value) {
  return value
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;");
}

function parseCsvLine(line) {
  const cells = [];
  let current = "";
  let inQuotes = false;
  for (let i = 0; i < line.length; i += 1) {
    const char = line[i];
    const next = line[i + 1];
    if (char === '"' && inQuotes && next === '"') {
      current += '"';
      i += 1;
      continue;
    }
    if (char === '"') {
      inQuotes = !inQuotes;
      continue;
    }
    if (char === "," && !inQuotes) {
      cells.push(current);
      current = "";
      continue;
    }
    current += char;
  }
  cells.push(current);
  return cells;
}

function pickRowValue(row, headerMap, key) {
  const index = headerMap[key];
  return index === undefined ? "" : (row[index] || "");
}

function renderGlossaryInventory(content) {
  const lines = content.split(/\r?\n/).filter((line) => line.trim().length);
  if (!lines.length) {
    return "<div class='empty-state'>内容がありません。</div>";
  }

  const rows = lines.map(parseCsvLine);
  const headers = rows[0];
  const headerMap = Object.fromEntries(headers.map((header, index) => [header, index]));
  const body = rows.slice(1);

  const cards = body.map((row) => {
    const source = escapeHtml(pickRowValue(row, headerMap, "Source"));
    const label = escapeHtml(pickRowValue(row, headerMap, "Label"));
    const jaTitle = escapeHtml(pickRowValue(row, headerMap, "JaTitle") || "未確定");
    const statusValue = pickRowValue(row, headerMap, "Status") || "unknown";
    const status = escapeHtml(statusValue);
    const statusClass = statusValue.toLowerCase().replace(/[^a-z_]/g, "");
    const evidence = escapeHtml(pickRowValue(row, headerMap, "Evidence") || "記録なし");
    const issue = escapeHtml(pickRowValue(row, headerMap, "Issue") || "");
    const notes = escapeHtml(pickRowValue(row, headerMap, "Notes") || "");

    return `
      <article class="glossary-card status-${statusClass}">
        <div class="glossary-head">
          <div>
            <div class="glossary-source">${source}</div>
            ${label ? `<div class="glossary-label">${label}</div>` : ""}
          </div>
          <span class="glossary-status">${status}</span>
        </div>
        <div class="glossary-ja">${jaTitle}</div>
        <div class="glossary-meta"><strong>Evidence</strong><span>${evidence}</span></div>
        ${issue ? `<div class="glossary-meta"><strong>Issue</strong><span>${issue}</span></div>` : ""}
        ${notes ? `<div class="glossary-notes">${notes}</div>` : ""}
      </article>
    `;
  }).join("");

  return `<div class="glossary-list">${cards || "<div class='empty-state'>行がありません。</div>"}</div>`;
}

function renderGlossaryInventorySummary(content) {
  const lines = content.split(/\r?\n/).filter((line) => line.trim().length);
  if (!lines.length) {
    return "<div class='empty-state'>inventory はまだありません。</div>";
  }

  const rows = lines.map(parseCsvLine);
  const headers = rows[0];
  const headerMap = Object.fromEntries(headers.map((header, index) => [header, index]));
  const body = rows.slice(1);
  const total = body.length;
  const readyRows = body.filter((row) => pickRowValue(row, headerMap, "Status") === "ready");
  const reviewRows = body.filter((row) => pickRowValue(row, headerMap, "NeedsHumanReview") === "yes");
  const unresolvedRows = body.filter((row) => pickRowValue(row, headerMap, "Status") !== "ready");

  const renderRow = (row) => {
    const source = escapeHtml(pickRowValue(row, headerMap, "Source"));
    const jaTitle = escapeHtml(pickRowValue(row, headerMap, "JaTitle") || "未提案");
    const statusValue = pickRowValue(row, headerMap, "Status") || "unknown";
    const status = escapeHtml(statusValue);
    const statusClass = statusValue.toLowerCase().replace(/[^a-z_]/g, "");
    const evidence = escapeHtml(pickRowValue(row, headerMap, "Evidence") || "");
    return `
      <tr class="status-${statusClass}">
        <td><strong>${source}</strong></td>
        <td>${jaTitle}</td>
        <td><span class="inline-status">${status}</span></td>
        <td>${evidence || "—"}</td>
      </tr>
    `;
  };

  return `
    <div class="inventory-summary">
      <div class="pending-action-card">
        <div>
          <h3>次にやること</h3>
          <p>この一覧を入力にして、VS Code 上の Codex セッションで glossary first pass を行ってください。完了したら GUI に戻り、単語チェック資源を確認します。</p>
        </div>
      </div>
      <div class="inventory-kpis">
        <div class="meta-chip"><span>抽出語</span><strong>${total}</strong></div>
        <div class="meta-chip"><span>ready</span><strong>${readyRows.length}</strong></div>
        <div class="meta-chip"><span>要 first pass</span><strong>${unresolvedRows.length}</strong></div>
        <div class="meta-chip"><span>要 human review</span><strong>${reviewRows.length}</strong></div>
      </div>
      <div class="status-view inventory-note">
        <h3>この一覧はまだ単語チェック資源ではありません</h3>
        <p>ここに出ているのは source から機械抽出したリンク候補です。Codex の glossary first pass 後に、人間が確認するための単語チェック資源が生成されます。</p>
      </div>
      <div class="table-wrap">
        <table class="artifact-table inventory-table">
          <thead>
            <tr>
              <th>原文</th>
              <th>現在の候補</th>
              <th>状態</th>
              <th>根拠</th>
            </tr>
          </thead>
          <tbody>
            ${(unresolvedRows.length ? unresolvedRows : body).map(renderRow).join("")}
          </tbody>
        </table>
      </div>
    </div>
  `;
}

function renderCsvTable(content) {
  const lines = content.split(/\r?\n/).filter((line) => line.trim().length);
  if (!lines.length) {
    return "<div class='empty-state'>内容がありません。</div>";
  }
  const rows = lines.map(parseCsvLine);
  const headers = rows[0];
  const body = rows.slice(1);
  const tableHead = headers.map((cell) => `<th>${escapeHtml(cell)}</th>`).join("");
  const tableBody = body.map((row) => {
    const cells = headers.map((_, index) => escapeHtml(row[index] || ""));
    const statusIndex = headers.indexOf("Status");
    const rowClass = statusIndex >= 0 ? ` status-${(row[statusIndex] || "").toLowerCase()}` : "";
    return `<tr class="${rowClass.trim()}">${cells.map((cell) => `<td>${cell}</td>`).join("")}</tr>`;
  }).join("");
  return `<div class="table-wrap"><table class="artifact-table"><thead><tr>${tableHead}</tr></thead><tbody>${tableBody}</tbody></table></div>`;
}

function renderMarkdown(content) {
  const lines = content.split(/\r?\n/);
  return lines.map((line) => {
    if (!line.trim()) {
      return "<div class='md-gap'></div>";
    }
    if (line.startsWith("### ")) {
      return `<h4>${escapeHtml(line.slice(4))}</h4>`;
    }
    if (line.startsWith("## ")) {
      return `<h3>${escapeHtml(line.slice(3))}</h3>`;
    }
    if (line.startsWith("# ")) {
      return `<h2>${escapeHtml(line.slice(2))}</h2>`;
    }
    if (line.startsWith("- ")) {
      return `<div class="md-bullet">${escapeHtml(line.slice(2))}</div>`;
    }
    return `<p>${escapeHtml(line)}</p>`;
  }).join("");
}

function renderArtifactHtml(path, content) {
  if (path.endsWith("glossary_inventory.csv")) {
    if (state.selectedArticle && getReviewStation(state.selectedArticle).mode === "glossary-pending") {
      return renderGlossaryInventorySummary(content);
    }
    return renderGlossaryInventory(content);
  }
  if (path.endsWith(".csv")) {
    return renderCsvTable(content);
  }
  if (path.endsWith(".md")) {
    return renderMarkdown(content);
  }
  return `<pre class="plain-block">${escapeHtml(content)}</pre>`;
}

function renderStatusMessage(title, body) {
  return `
    <div class="status-view">
      <h3>${escapeHtml(title)}</h3>
      <p>${escapeHtml(body)}</p>
    </div>
  `;
}

function applyReviewLayout(mode) {
  artifactsPanel.dataset.mode = mode;
  const compact = mode === "glossary-review" || mode === "final-output" || mode === "source-init";
  referenceColumn.hidden = compact;
  previewColumn.hidden = compact || mode === "glossary-pending";
}

async function loadViewer(selectEl, viewerEl, path) {
  if (!state.selectedSlug || !path) {
    viewerEl.innerHTML = "<div class='empty-state'>表示対象がありません。</div>";
    return;
  }
  try {
    const payload = await api(`/api/articles/${encodeURIComponent(state.selectedSlug)}/file?path=${encodeURIComponent(path)}`);
    selectEl.value = path;
    viewerEl.innerHTML = renderArtifactHtml(path, payload.content);
  } catch (error) {
    viewerEl.innerHTML = `<div class='empty-state'>${escapeHtml(error.message)}</div>`;
  }
}

function getWorkflowModel(article) {
  const metadata = article.metadata || {};
  const stages = [
    {
      key: "source",
      label: "Source Freeze",
      description: "英語ソースを固定し、記事ディレクトリを初期化した段階です。",
      done: hasFile(article, "source/original.wiki"),
      current: !metadata.glossary_ready,
    },
    {
      key: "glossary",
      label: "Glossary Resolution",
      description: "リンク先タイトルの解決とレビュー用パケット生成を行う段階です。",
      done: Boolean(metadata.glossary_ready),
      current: Boolean(hasFile(article, "glossary/glossary_inventory.csv")) && !metadata.glossary_ready,
    },
    {
      key: "glossary_review",
      label: "Human Glossary Review",
      description: "人間が glossary review を確認し、translation に進む判断を行う段階です。",
      done: Boolean(metadata.glossary_review_completed),
      current: Boolean(metadata.glossary_ready) && !metadata.glossary_review_completed,
    },
    {
      key: "translation",
      label: "Translation",
      description: "下訳、レビュー、QA、translation.wiki 確定までを含む段階です。",
      done: Boolean(metadata.finalized),
      current: Boolean(metadata.glossary_review_completed) && !metadata.finalized,
    },
    {
      key: "refinement",
      label: "Optional Refinement",
      description: "必要な場合だけ refined_translation.wiki を作る任意段階です。",
      done: Boolean(metadata.refined_finalized),
      current: Boolean(metadata.finalized) && !metadata.refined_finalized,
      optional: true,
    },
  ];

  let nextStep = {
    title: "状態を確認してください",
    body: "この記事の metadata.json とレビュー用ファイルを見て、次の操作を判断してください。",
    primaryAction: null,
    secondaryAction: null,
    suggested: [],
  };

  if (!hasFile(article, "source/original.wiki")) {
    nextStep = {
      title: "記事が初期化されていません",
      body: "作成に失敗した可能性があります。上部の実行状況を確認してください。",
      primaryAction: null,
      secondaryAction: null,
      suggested: [],
    };
  } else if (!metadata.glossary_ready) {
    const latestGlossaryJob = getLatestJobForArticle(article, ["start_glossary", "ai_glossary"]);
    const glossaryFailed = latestGlossaryJob?.status === "failed";
    nextStep = {
      title: glossaryFailed ? "VS Code で glossary をやり直す" : "VS Code で glossary を解決する",
      body: glossaryFailed
        ? "ブラウザからの glossary automation は使いません。VS Code 上でやり直してから GUI に戻ってください。"
        : "開始で source freeze と inventory 作成までは完了しています。ここからの glossary 解決は VS Code 上の Codex セッションで行います。",
      primaryAction: null,
      secondaryAction: null,
      suggested: ["glossary/glossary_inventory.csv", "source/original.wiki"],
    };
  } else if (!metadata.glossary_review_completed) {
    nextStep = {
      title: "単語チェックを確認して承認する",
      body: "単語チェック資源を確認し、問題なければ本文作成へ進みます。",
      primaryAction: "approve_glossary",
      secondaryAction: null,
      suggested: ["glossary/glossary_review.md", "glossary/glossary.md"],
    };
  } else if (!metadata.translation_ready) {
    nextStep = {
      title: "Translation の作業面を作る",
      body: "glossary 承認済みです。translation 作業面を生成します。",
      primaryAction: "start_translation",
      secondaryAction: null,
      suggested: ["source/original_lined.wiki", "translation/edit.wiki"],
    };
  } else if (!hasFile(article, "translation/draft.wiki")) {
    nextStep = {
      title: "VS Code で draft を作成する",
      body: "`translation/draft.wiki` と `translation/edit.wiki` を作成したら、GUI に戻って review を続けます。",
      primaryAction: null,
      secondaryAction: null,
      suggested: ["source/original_lined.wiki", "translation/edit.wiki"],
    };
  } else if (!metadata.finalized) {
    nextStep = {
      title: "Translation をレビューして確定する",
      body: "edit.wiki をレビューし、QA 後に確定へ進みます。",
      primaryAction: "test_translation",
      secondaryAction: "finalize_translation",
      suggested: ["translation/edit.wiki", "translation/draft_alerts.md", "translation/qa_checklist.md"],
    };
  } else if (!metadata.refinement_ready) {
    nextStep = {
      title: "ここで完了です",
      body: "translation.wiki は確定済みです。必要な場合だけ refinement を開始します。",
      primaryAction: "start_refinement",
      secondaryAction: null,
      suggested: ["translation/translation.wiki"],
    };
  } else if (!metadata.refinement_review_completed) {
    nextStep = {
      title: "Refinement review を確認する",
      body: "review packet を確認し、採用するなら承認します。必要な AI refinement 作業は VS Code 上の Codex セッションで行います。",
      primaryAction: "approve_refinement",
      secondaryAction: null,
      suggested: ["refinement/refinement_review.md", "refinement/refined_edit.wiki"],
    };
  } else if (!metadata.refined_finalized) {
    nextStep = {
      title: "Refinement を確定する",
      body: "refined_edit.wiki を確認し、QA 後に確定します。",
      primaryAction: "test_refinement",
      secondaryAction: "finalize_refinement",
      suggested: ["refinement/refined_edit.wiki"],
    };
  } else {
    nextStep = {
      title: "全工程が完了しています",
      body: "成果物確認のみ可能です。",
      primaryAction: null,
      secondaryAction: null,
      suggested: ["refinement/refined_translation.wiki", "translation/translation.wiki"],
    };
  }

  return { stages, nextStep };
}

function createActionButton(action, variant = "ghost") {
  const button = document.createElement("button");
  button.textContent = ACTION_LABELS[action] || action;
  if (variant === "ghost") {
    button.className = "ghost";
  }
  button.addEventListener("click", async () => {
    try {
      await runAction(action);
    } catch (error) {
      window.alert(error.message);
    }
  });
  return button;
}

function createFileJumpButton(path) {
  const button = document.createElement("button");
  button.className = "ghost";
  button.textContent = path;
  button.addEventListener("click", async () => {
    state.selectedFile = path;
    fileSelect.value = path;
    await loadFile();
  });
  return button;
}

function formatDate(value) {
  if (!value) {
    return "n/a";
  }
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) {
    return String(value);
  }
  return date.toLocaleString("ja-JP");
}

async function api(path, options = {}) {
  const response = await fetch(path, {
    headers: {
      "Content-Type": "application/json",
      ...options.headers,
    },
    ...options,
  });
  const payload = await response.json().catch(() => ({}));
  if (!response.ok) {
    throw new Error(payload.error || `HTTP ${response.status}`);
  }
  return payload;
}

async function loadArticles(preferredSlug = state.selectedSlug) {
  const payload = await api("/api/articles");
  state.articles = payload.articles;
  renderArticles();

  const target = preferredSlug && state.articles.find((item) => item.slug === preferredSlug)
    ? preferredSlug
    : state.articles[0]?.slug || null;
  state.selectedSlug = target;
  if (target) {
    await loadArticle(target);
  } else {
    renderEmptyArticle();
  }
}

function renderArticles() {
  articleList.innerHTML = "";
  for (const article of state.articles) {
    const fragment = articleTemplate.content.cloneNode(true);
    const button = fragment.querySelector(".article-item");
    const status = article.metadata.status || "no metadata";
    const model = getWorkflowModel(article);
    const completed = model.stages.filter((stage) => stage.done).length;
    button.classList.toggle("active", article.slug === state.selectedSlug);
    fragment.querySelector(".article-name").textContent = safeDecode(article.title);
    fragment.querySelector(".article-meta").textContent = `${status} | ${completed}/${model.stages.length}`;
    button.addEventListener("click", async () => {
      state.selectedSlug = article.slug;
      renderArticles();
      await loadArticle(article.slug);
    });
    articleList.appendChild(fragment);
  }
}

function renderEmptyArticle() {
  state.selectedArticle = null;
  articleTitle.textContent = "未選択";
  articleStatus.textContent = "no article";
  nextStepTitle.textContent = "記事を選択してください";
  nextStepBody.textContent = "左の一覧から記事を選ぶと次アクションを表示します。";
  primaryAction.textContent = "実行不可";
  primaryAction.disabled = true;
  secondaryAction.hidden = true;
  stageList.innerHTML = "";
  progressSummary.textContent = "0 / 0";
  suggestedActions.innerHTML = "";
  metadataStrip.innerHTML = "";
  fileSelect.innerHTML = "";
  referenceSelect.innerHTML = "";
  previewSelect.innerHTML = "";
  reviewModeChip.textContent = "no review";
  reviewRoleCopy.textContent = "工程に応じた主作業面を表示します。";
  referenceTitle.textContent = "参照";
  editorTitle.textContent = "編集";
  previewTitle.textContent = "確認";
  fileEditor.value = "";
  fileEditor.disabled = true;
  fileRendered.hidden = false;
  fileEditor.hidden = true;
  fileRendered.innerHTML = "<div class='empty-state'>ここに確認対象ファイルを表示します。</div>";
  referenceViewer.innerHTML = "<div class='empty-state'>参照ファイルを表示します。</div>";
  previewViewer.innerHTML = "<div class='empty-state'>確認用ファイルを表示します。</div>";
  fileMeta.textContent = "記事を選択してください。";
  saveFileButton.hidden = false;
  saveFileButton.disabled = false;
}

async function loadArticle(slug) {
  const payload = await api(`/api/articles/${encodeURIComponent(slug)}`);
  const article = payload.article;
  state.selectedSlug = slug;
  state.selectedArticle = article;
  articleTitle.textContent = safeDecode(article.title);
  articleStatus.textContent = article.metadata.status || "no metadata";
  renderWorkflow(article);
  renderFiles(article);
  renderArticles();
}

function renderWorkflow(article) {
  const metadata = article.metadata || {};
  const { stages, nextStep } = getWorkflowModel(article);
  const completed = stages.filter((stage) => stage.done).length;

  progressSummary.textContent = `${completed} / ${stages.length}`;
  stageList.innerHTML = "";
  for (const stage of stages) {
    const li = document.createElement("li");
    li.className = "stage-item";
    if (stage.done) {
      li.classList.add("done");
    } else if (stage.current) {
      li.classList.add("current");
    }
    li.innerHTML = `
      <span class="stage-dot"></span>
      <div class="stage-copy">
        <strong>${stage.label}${stage.optional ? " <span class='optional-tag'>optional</span>" : ""}</strong>
        <span>${stage.description}</span>
      </div>
    `;
    stageList.appendChild(li);
  }

  nextStepTitle.textContent = nextStep.title;
  nextStepBody.textContent = nextStep.body;

  if (nextStep.primaryAction) {
    primaryAction.textContent = ACTION_LABELS[nextStep.primaryAction];
    primaryAction.disabled = false;
    primaryAction.onclick = async () => {
      try {
        await runAction(nextStep.primaryAction);
      } catch (error) {
        window.alert(error.message);
      }
    };
  } else {
    primaryAction.textContent = "次アクションなし";
    primaryAction.disabled = true;
    primaryAction.onclick = null;
  }

  if (nextStep.secondaryAction) {
    secondaryAction.hidden = false;
    secondaryAction.textContent = ACTION_LABELS[nextStep.secondaryAction];
    secondaryAction.onclick = async () => {
      try {
        await runAction(nextStep.secondaryAction);
      } catch (error) {
        window.alert(error.message);
      }
    };
  } else {
    secondaryAction.hidden = true;
    secondaryAction.onclick = null;
  }

  suggestedActions.innerHTML = "";
  for (const path of nextStep.suggested.filter((item) => hasFile(article, item))) {
    suggestedActions.appendChild(createFileJumpButton(path));
  }

  const summaryItems = [
    ["slug", article.slug],
    ["revision", metadata.revision_id || "n/a"],
    ["fetched", metadata.fetched_at || "n/a"],
    ["source", metadata.source_url || "n/a"],
  ];
  metadataStrip.innerHTML = "";
  for (const [label, value] of summaryItems) {
    const div = document.createElement("div");
    div.className = "meta-chip";
    div.innerHTML = `<span>${label}</span><strong>${value}</strong>`;
    metadataStrip.appendChild(div);
  }
}

function renderFiles(article) {
  const existingFiles = article.files.filter((file) => file.exists);
  const existingPaths = existingFiles.map((file) => file.path);
  const station = getReviewStation(article);
  applyReviewLayout(station.mode);
  reviewModeChip.textContent = station.mode;
  reviewRoleCopy.textContent = station.roleCopy;
  referenceTitle.textContent = station.referenceTitle;
  editorTitle.textContent = station.editorTitle;
  previewTitle.textContent = station.previewTitle;
  fileSelect.innerHTML = "";
  referenceSelect.innerHTML = "";
  previewSelect.innerHTML = "";
  const mainOptions = Array.from(new Set([
    ...((station.main && existingPaths.includes(station.main)) ? [station.main] : []),
    ...existingPaths,
  ]));
  const visibleMainOptions = station.main ? mainOptions : [];
  for (const path of visibleMainOptions) {
    const option = document.createElement("option");
    option.value = path;
    option.textContent = path;
    fileSelect.appendChild(option);
  }
  if (!existingFiles.length) {
    state.selectedFile = null;
    fileEditor.value = "";
    fileEditor.disabled = true;
    fileRendered.hidden = false;
    fileEditor.hidden = true;
    fileRendered.innerHTML = "<div class='empty-state'>ここに確認対象ファイルを表示します。</div>";
    referenceViewer.innerHTML = "<div class='empty-state'>参照ファイルを表示します。</div>";
    previewViewer.innerHTML = "<div class='empty-state'>確認用ファイルを表示します。</div>";
    fileMeta.textContent = "まだ成果物がありません。";
    return;
  }
  if (!station.main) {
    state.selectedFile = null;
    fileEditor.value = "";
    fileEditor.disabled = true;
    fileRendered.hidden = false;
    fileEditor.hidden = true;
    reviewModeChip.textContent = station.mode;
    fileRendered.innerHTML = renderStatusMessage("今やること", "VS Code 上の Codex セッションで glossary first pass を行ってください。完了後に GUI へ戻ると単語チェック資源を確認できます。");
    referenceViewer.innerHTML = station.reference
      ? "<div class='empty-state'>右の原文を参照しながら、VS Code 側で glossary を解決します。</div>"
      : "<div class='empty-state'>この段階では参照面を表示しません。</div>";
    previewViewer.innerHTML = station.preview
      ? "<div class='empty-state'>inventory は機械抽出済みです。人間レビューは review packet 生成後です。</div>"
      : "<div class='empty-state'>この段階では確認面を表示しません。</div>";
    fileMeta.textContent = "inventory は初期抽出済みです。単語チェック資源は glossary first pass 完了後に表示されます。";
    if (station.reference) {
      referenceSelect.innerHTML = "";
      const option = document.createElement("option");
      option.value = station.reference;
      option.textContent = station.reference;
      referenceSelect.appendChild(option);
      referenceSelect.value = station.reference;
      void loadViewer(referenceSelect, referenceViewer, station.reference);
    } else {
      referenceSelect.innerHTML = "";
    }
    if (station.preview) {
      previewSelect.innerHTML = "";
      const option = document.createElement("option");
      option.value = station.preview;
      option.textContent = station.preview;
      previewSelect.appendChild(option);
      previewSelect.value = station.preview;
      void loadViewer(previewSelect, previewViewer, station.preview);
    } else {
      previewSelect.innerHTML = "";
    }
    return;
  }
  state.selectedFile = mainOptions.includes(state.selectedFile)
    ? state.selectedFile
    : (mainOptions.includes(station.main) ? station.main : mainOptions[0]);
  fileSelect.value = state.selectedFile;
  renderReviewStation(article, station, existingPaths);
  void loadFile();
}

function renderReviewStation(article, station, existingPaths) {
  reviewModeChip.textContent = station.mode;
  reviewRoleCopy.textContent = station.roleCopy;
  referenceTitle.textContent = station.referenceTitle;
  editorTitle.textContent = station.editorTitle;
  previewTitle.textContent = station.previewTitle;

  if (station.mode === "source-init") {
    referenceSelect.innerHTML = "";
    previewSelect.innerHTML = "";
    return;
  }

  const preferred = getReviewContext(article, state.selectedFile);
  const referenceOptions = Array.from(new Set([
    ...(station.reference && existingPaths.includes(station.reference) ? [station.reference] : []),
    ...(preferred.reference && existingPaths.includes(preferred.reference) ? [preferred.reference] : []),
    ...existingPaths,
  ]));
  const previewOptions = Array.from(new Set([
    ...(station.preview && existingPaths.includes(station.preview) ? [station.preview] : []),
    ...(preferred.preview && existingPaths.includes(preferred.preview) ? [preferred.preview] : []),
    ...existingPaths,
  ]));

  referenceSelect.innerHTML = "";
  previewSelect.innerHTML = "";

  for (const path of referenceOptions) {
    const option = document.createElement("option");
    option.value = path;
    option.textContent = path;
    referenceSelect.appendChild(option);
  }
  for (const path of previewOptions) {
    const option = document.createElement("option");
    option.value = path;
    option.textContent = path;
    previewSelect.appendChild(option);
  }

  if (referenceOptions.length) {
    referenceSelect.value = referenceOptions.includes(station.reference) ? station.reference : referenceOptions[0];
  }
  if (previewOptions.length) {
    previewSelect.value = previewOptions.includes(station.preview) ? station.preview : previewOptions[0];
  }
}

async function loadFile() {
  if (!state.selectedSlug || !state.selectedFile) {
    return;
  }
  const payload = await api(`/api/articles/${encodeURIComponent(state.selectedSlug)}/file?path=${encodeURIComponent(state.selectedFile)}`);
  const station = state.selectedArticle ? getReviewStation(state.selectedArticle) : null;
  const editable = Boolean(payload.editable && station?.editable);
  fileEditor.value = payload.content;
  fileEditor.disabled = !editable;
  fileEditor.hidden = !editable;
  fileRendered.hidden = editable;
  saveFileButton.hidden = !editable;
  saveFileButton.disabled = !editable;
  fileSelect.hidden = !editable && station?.mode === "glossary-pending";
  if (editable) {
    fileMeta.textContent = `${state.selectedFile} を編集できます。`;
  } else {
    fileRendered.innerHTML = renderArtifactHtml(state.selectedFile, payload.content);
    fileMeta.textContent = `${state.selectedFile} は確認用表示です。`;
  }
  await loadViewer(referenceSelect, referenceViewer, referenceSelect.value);
  await loadViewer(previewSelect, previewViewer, previewSelect.value);
}

async function saveFile() {
  if (!state.selectedSlug || !state.selectedFile) {
    return;
  }
  await api(`/api/articles/${encodeURIComponent(state.selectedSlug)}/file`, {
    method: "PUT",
    body: JSON.stringify({
      path: state.selectedFile,
      content: fileEditor.value,
    }),
  });
  fileMeta.textContent = `${state.selectedFile} を保存しました。`;
  await loadArticles(state.selectedSlug);
}

async function runAction(action) {
  if (!state.selectedSlug) {
    window.alert("先に記事を選択してください。");
    return;
  }
  const payload = await api(`/api/articles/${encodeURIComponent(state.selectedSlug)}/actions`, {
    method: "POST",
    body: JSON.stringify({ action }),
  });
  state.selectedJobId = payload.job.id;
  await loadJobs();
  startJobPolling();
}

async function loadJobs() {
  const payload = await api("/api/jobs");
  state.jobs = payload.jobs;
  if (!state.selectedJobId && state.jobs.length) {
    state.selectedJobId = state.jobs[0].id;
  }
  renderJobs();
}

function renderJobs() {
  jobList.innerHTML = "";
  for (const job of state.jobs) {
    const fragment = jobTemplate.content.cloneNode(true);
    const button = fragment.querySelector(".job-item");
    button.classList.toggle("active", job.id === state.selectedJobId);
    fragment.querySelector(".job-name").textContent = job.title;
    fragment.querySelector(".job-meta").textContent = `${job.status} | ${formatDate(job.created_at * 1000)}`;
    button.addEventListener("click", () => {
      state.selectedJobId = job.id;
      renderJobs();
    });
    jobList.appendChild(fragment);
  }
  const active = state.jobs.find((job) => job.id === state.selectedJobId);
  if (active) {
    jobLog.textContent = active.logs.join("\n") || "ログはまだありません。";
  } else {
    jobLog.textContent = "ジョブを選択するとログが表示されます。";
  }
  renderJobBanner(active);
}

function setSidebarOpen(open) {
  workspaceGrid.classList.toggle("sidebar-open", open);
  toggleSidebarButton.textContent = open ? "記事一覧を閉じる" : "記事一覧";
}

function renderJobBanner(activeJob) {
  const runningJob = state.jobs.find((job) => job.status === "queued" || job.status === "running");
  const failedJob = state.jobs.find((job) => job.status === "failed");
  const target = runningJob || failedJob || activeJob;

  if (!target) {
    jobBanner.hidden = true;
    createArticleButton.disabled = false;
    return;
  }

  const lastLog = [...target.logs].reverse().find((line) => line && !line.startsWith("$")) || "";
  jobBanner.hidden = false;
  jobBanner.dataset.state = target.status;
  jobBannerState.textContent = target.status;
  jobBannerTitle.textContent = target.title;
  jobBannerDetail.textContent = target.error || lastLog || "処理中です。";
  createArticleButton.disabled = Boolean(runningJob);
}

function syncSelectedArticleFromJobs() {
  const selectedJob = state.jobs.find((job) => job.id === state.selectedJobId);
  if (!selectedJob) {
    return;
  }

  const completedSlug = selectedJob.result?.slug || selectedJob.article_slug;
  if (completedSlug && state.articles.some((article) => article.slug === completedSlug)) {
    state.selectedSlug = completedSlug;
    state.pendingTitle = "";
    return;
  }

  if (state.pendingTitle) {
    const match = state.articles.find((article) => article.title === state.pendingTitle);
    if (match) {
      state.selectedSlug = match.slug;
      state.pendingTitle = "";
    }
  }
}

function startJobPolling() {
  if (state.jobPollHandle) {
    clearInterval(state.jobPollHandle);
  }
  state.jobPollHandle = window.setInterval(async () => {
    await loadJobs();
    const running = state.jobs.some((job) => job.status === "queued" || job.status === "running");
    if (!running) {
      clearInterval(state.jobPollHandle);
      state.jobPollHandle = null;
      await loadArticles();
      syncSelectedArticleFromJobs();
      await loadArticles(state.selectedSlug);
    }
  }, 2000);
}

articleForm.addEventListener("submit", async (event) => {
  event.preventDefault();
  const form = new FormData(articleForm);
  const title = String(form.get("title") || "").trim();
  if (!title) {
    return;
  }
  state.pendingTitle = title;
  const payload = await api("/api/articles", {
    method: "POST",
    body: JSON.stringify({ title }),
  });
  state.selectedSlug = slugifyTitle(title);
  state.selectedJobId = payload.job.id;
  await loadJobs();
  startJobPolling();
});

fileSelect.addEventListener("change", async () => {
  state.selectedFile = fileSelect.value;
  if (state.selectedArticle) {
    renderReviewStation(state.selectedArticle, getReviewStation(state.selectedArticle), getExistingPaths(state.selectedArticle));
  }
  await loadFile();
});

referenceSelect.addEventListener("change", async () => {
  await loadViewer(referenceSelect, referenceViewer, referenceSelect.value);
});

previewSelect.addEventListener("change", async () => {
  await loadViewer(previewSelect, previewViewer, previewSelect.value);
});

document.querySelector("#reload-file").addEventListener("click", async () => {
  await loadFile();
});

document.querySelector("#save-file").addEventListener("click", async () => {
  try {
    await saveFile();
  } catch (error) {
    window.alert(error.message);
  }
});

document.querySelector("#refresh-articles").addEventListener("click", async () => {
  await loadArticles(state.selectedSlug);
});

toggleSidebarButton.addEventListener("click", () => {
  setSidebarOpen(!workspaceGrid.classList.contains("sidebar-open"));
});

document.querySelector("#refresh-jobs").addEventListener("click", async () => {
  await loadJobs();
});

async function bootstrap() {
  try {
    setSidebarOpen(false);
    await loadArticles();
    await loadJobs();
    if (state.jobs.some((job) => job.status === "queued" || job.status === "running")) {
      startJobPolling();
    }
  } catch (error) {
    jobLog.textContent = error.message;
  }
}

void bootstrap();
