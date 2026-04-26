# Wikipedia日本語版 出典テンプレートリファレンス

このドキュメントはWikipedia日本語版の出典記載に使用されるテンプレートと構文をまとめたものです。

---

## 1. 基本構文

### 脚注（ref タグ）

```wiki
本文にある記述<ref>出典情報</ref>は、脚注として表示される。

本文の末尾に以下を配置:
== 脚注 ==
{{Reflist}}
または
<references />
```

### 名前付き脚注（再利用）

```wiki
初回: <ref name="source1">出典情報</ref>
再利用: <ref name="source1" />
```

---

## 2. Cite系テンプレート

### {{Cite web}} - ウェブサイト

```wiki
{{Cite web
|url=https://example.com/article
|title=記事タイトル
|website=サイト名
|publisher=発行者（省略可）
|date=2024-01-15
|accessdate=2024-12-28
|language=ja
}}
```

**表示例:**
「記事タイトル」『サイト名』、2024年1月15日。2024年12月28日閲覧。

### {{Cite web ja}} - 日本語ウェブサイト用

```wiki
{{Cite web ja
|url=
|title=
|website=
|date=
|accessdate=
}}
```

### {{Cite book}} - 書籍

```wiki
{{Cite book
|和書
|author=著者名
|title=書籍タイトル
|publisher=出版社
|year=2020
|page=123
|isbn=978-4-XXXX-XXXX-X
}}
```

**洋書の場合:**
```wiki
{{Cite book
|last=Smith
|first=John
|title=Book Title
|publisher=Publisher Name
|year=2020
|page=123
|isbn=978-0-XXXX-XXXX-X
}}
```

### {{Cite journal}} - 学術論文

```wiki
{{Cite journal
|和書
|author=著者名
|title=論文タイトル
|journal=雑誌名
|volume=10
|issue=2
|pages=45-60
|year=2022
|doi=10.1234/xxxxx
}}
```

### {{Cite news}} - ニュース記事

```wiki
{{Cite news
|title=記事見出し
|newspaper=新聞名
|date=2024-01-15
|page=3
|url=（電子版の場合）
|accessdate=
}}
```

---

## 3. 短縮脚注スタイル

### {{Sfn}} - 短縮脚注

本文中に使用し、参考文献一覧と連携する。

```wiki
本文の記述{{Sfn|Smith|2020|p=123}}は脚注として表示される。

== 参考文献 ==
* {{Cite book |last=Smith |first=John |title=Example |year=2020 |ref=harv}}
```

**注意:** Citeテンプレートに `|ref=harv` を付ける必要がある。

### {{Harvnb}} - ハーバード方式（括弧なし）

```wiki
{{Harvnb|Smith|2020|p=123}}
```

### {{Harv}} - ハーバード方式（括弧あり）

```wiki
{{Harv|Smith|2020|p=123}}
```

---

## 4. 注釈

### {{Efn}} - 注釈（説明脚注）

出典ではなく、補足説明に使用。

```wiki
本文の記述{{Efn|この点については議論がある}}。

== 注釈 ==
{{notelist}}
```

### {{Notelist}} - 注釈一覧

```wiki
== 注釈 ==
{{Notelist}}
```

---

## 5. 特殊用途

### {{R}} - 参照

```wiki
詳細は{{R|source1}}を参照。
```

### {{Rp}} - ページ番号

```wiki
本文<ref name="book1">書籍情報</ref>{{Rp|45}}
→ 同じ出典の異なるページを参照
```

---

## 6. フォーマット上の注意

### 重複出典の扱い
- 同一出典を複数箇所で使う場合は `<ref name="xxx">` で名前を付け、再利用時は `<ref name="xxx" />` とする
- 完全に同一の出典情報が2回以上記述されている場合は統合すべき

### 必須項目と任意項目
- 必須: url（Cite web）, title, accessdate（Cite web）
- 任意: publisher, language, author, date など
- **キーのみで値が空の項目はそのまま残してよい**（削除不要）

### 日本語文献の指定
- `|和書` パラメータを追加すると、著者名などが日本語形式で表示される

---

## 7. 参考リンク（Wikipedia日本語版）

- Wikipedia:出典を明記する
- Help:脚注
- Template:Cite web
- Template:Cite book
- Template:Sfn
