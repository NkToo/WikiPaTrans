---
name: fetch_transcription_rules
description: Wikipediaの外来語表記法ページを取得し、翻訳ルールとして構造化して保存するスキル
---

# 外来語表記法取得スキル

このスキルは、Wikipedia日本語版の「外来語表記法」ページを取得し、AIが参照しやすいMarkdown形式のルールファイルとして保存します。

## 手順

1.  **ページ特定**:
    *   翻訳対象の記事に関連する言語の表記法ページを特定する（例: `Wikipedia:外来語表記法/セルビア・クロアチア語`）。
    *   APIでページが存在することを確認する。

2.  **内容取得**:
    *   **絶対禁止**: `Invoke-WebRequest` や `browser_subagent` を直接使用してはならない。
    *   **必須手順**: `scripts/get_wikipedia.ps1` を使用し、`-Lang "ja"` および `-Title` を指定してWikiソースを取得する。

3.  **構造化と保存**:
    *   取得したWikiソースを解析し、以下の情報を抽出する：
        *   母音の転写ルール
        *   子音の転写ルール
        *   特殊な組み合わせのルール
    *   抽出した情報をMarkdownの表形式に整理する。
    *   **新しいスキルとして保存する**:
        *   パス: `.claude/skills/transcription_<言語コード>/SKILL.md`
        *   内容: YAML frontmatter（name, description）付きで保存すること。これで次回から自動的に読み込まれるようになる。

## 使用例

User: "セルビア語の転写ルールを用意して"
AI: (このスキルを呼び出し、`rules/serbian.md` を作成する)
