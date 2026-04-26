param(
    [Parameter(Mandatory = $true)]
    [string]$ArticleDir
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "ArticleLayout.ps1")

function Find-RefinedLineNumber {
    param(
        [string[]]$Lines,
        [string]$Needle
    )

    if ([string]::IsNullOrWhiteSpace($Needle)) {
        return $null
    }

    for ($index = 0; $index -lt $Lines.Count; $index++) {
        if ($Lines[$index].Contains($Needle)) {
            return ($index + 1)
        }
    }

    return $null
}

function Get-IndentedField {
    param(
        [string[]]$Details,
        [string]$FieldName
    )

    foreach ($detail in $Details) {
        if ($detail -match ('^\s*-\s*{0}:\s*(.+)$' -f [regex]::Escape($FieldName))) {
            return $Matches[1].Trim().Replace('`', '')
        }
    }

    return ""
}

function Remove-MarkerPrefix {
    param([string]$Line)

    if ($Line -match '^\[-\d{3}-\](.*)$') {
        return $Matches[1].Trim()
    }

    return $Line.Trim()
}

function Parse-DraftAlertBullets {
    param([string]$Body)

    $items = New-Object System.Collections.Generic.List[object]
    $current = $null

    foreach ($line in ($Body -split "\r?\n")) {
        if ($line -match '^-\s+line\s+(?<marker>\d+):\s+`?(?<headline>.+?)`?\s*$') {
            $current = [pscustomobject]@{
                Marker   = $Matches["marker"]
                Headline = $Matches["headline"].Trim()
                Details  = New-Object System.Collections.Generic.List[string]
            }
            $items.Add($current)
            continue
        }

        if ($null -ne $current -and -not [string]::IsNullOrWhiteSpace($line)) {
            $current.Details.Add($line.TrimEnd())
        }
    }

    return $items
}

function Get-TermSnippet {
    param(
        [string]$Text,
        [string]$Needle
    )

    if ([string]::IsNullOrWhiteSpace($Text)) {
        return ""
    }

    if ([string]::IsNullOrWhiteSpace($Needle) -or -not $Text.Contains($Needle)) {
        return $Text
    }

    $needleIndex = $Text.IndexOf($Needle)
    if ($needleIndex -ge 0) {
        $start = $needleIndex
        while ($start -gt 0 -and "。！？".IndexOf($Text[$start - 1]) -eq -1) {
            $start--
        }

        $end = $needleIndex + $Needle.Length
        while ($end -lt $Text.Length -and "。！？".IndexOf($Text[$end]) -eq -1) {
            $end++
        }
        if ($end -lt $Text.Length) {
            $end++
        }

        return $Text.Substring($start, $end - $start).Trim()
    }

    return $Text
}

function Convert-EnglishCategoryToSuggestion {
    param([string]$CategoryLine)

    $name = $CategoryLine
    if ($name -match '^\[\[Category:(.+?)\]\]$') {
        $name = $Matches[1]
    }

    $sortKey = ""
    if ($name -match '^(.+?)\|(.+)$') {
        $name = $Matches[1]
        $sortKey = $Matches[2]
    }

    switch -Regex ($name) {
        '^Swedish Army generals$' { return "スウェーデンの陸軍大将" }
        '^Caroleans$' { return "カロリーネル" }
        "^Swedish military personnel of the Nine Years' War$" { return "九年戦争期のスウェーデン軍人" }
        '^Swedish military personnel of the Great Northern War$' { return "大北方戦争期のスウェーデン軍人" }
        '^Armfelt family$' {
            if ([string]::IsNullOrWhiteSpace($sortKey)) {
                return "アルムフェルト家"
            }
            if ($sortKey -eq "Carl Gustaf") {
                return "アルムフェルト家|カール・グスタフ"
            }
            return ("アルムフェルト家|{0}" -f $sortKey)
        }
        '^People from Swedish Ingria$' { return "スウェーデン領イングリア出身の人物" }
        default { return "" }
    }
}

function Get-CategoryLineName {
    param([string]$CategoryLine)

    $name = $CategoryLine
    if ($name -match '^\[\[Category:(.+?)\]\]$') {
        $name = $Matches[1]
    }

    if ($name -match '^(.+?)\|(.+)$') {
        $name = $Matches[1]
    }

    return $name
}

function Get-CategoryProposalMetadata {
    param([string]$CategoryLine)

    $name = Get-CategoryLineName -CategoryLine $CategoryLine

    switch ($name) {
        'Swedish Army generals' {
            return [pscustomobject]@{
                Suggestion = "スウェーデンの陸軍大将"
                Ancestors = @(
                    [pscustomobject]@{ En = "Swedish Army generals"; Ja = "スウェーデンの陸軍大将"; Status = "proposal" }
                    [pscustomobject]@{ En = "Army generals"; Ja = "陸軍大将"; Status = "exists" }
                    [pscustomobject]@{ En = "Military personnel by rank"; Ja = "軍人"; Status = "exists" }
                )
            }
        }
        'Caroleans' {
            return [pscustomobject]@{
                Suggestion = "カロリーネル"
                Ancestors = @(
                    [pscustomobject]@{ En = "Caroleans"; Ja = "カロリーネル"; Status = "proposal" }
                    [pscustomobject]@{ En = "Swedish military personnel"; Ja = "スウェーデンの軍人"; Status = "exists" }
                    [pscustomobject]@{ En = "Military personnel"; Ja = "軍人"; Status = "exists" }
                )
            }
        }
        "Swedish military personnel of the Nine Years' War" {
            return [pscustomobject]@{
                Suggestion = "九年戦争期のスウェーデン軍人"
                Ancestors = @(
                    [pscustomobject]@{ En = "Swedish military personnel of the Nine Years' War"; Ja = "九年戦争期のスウェーデン軍人"; Status = "proposal" }
                    [pscustomobject]@{ En = "Nine Years' War military personnel"; Ja = "九年戦争の人物"; Status = "proposal" }
                    [pscustomobject]@{ En = "Swedish military personnel"; Ja = "スウェーデンの軍人"; Status = "exists" }
                )
            }
        }
        'Swedish military personnel of the Great Northern War' {
            return [pscustomobject]@{
                Suggestion = "大北方戦争期のスウェーデン軍人"
                Ancestors = @(
                    [pscustomobject]@{ En = "Swedish military personnel of the Great Northern War"; Ja = "大北方戦争期のスウェーデン軍人"; Status = "proposal" }
                    [pscustomobject]@{ En = "Great Northern War military personnel"; Ja = "大北方戦争の人物"; Status = "proposal" }
                    [pscustomobject]@{ En = "Swedish military personnel"; Ja = "スウェーデンの軍人"; Status = "exists" }
                )
            }
        }
        'Armfelt family' {
            return [pscustomobject]@{
                Suggestion = "アルムフェルト家|カール・グスタフ"
                Ancestors = @(
                    [pscustomobject]@{ En = "Armfelt family"; Ja = "アルムフェルト家"; Status = "proposal" }
                    [pscustomobject]@{ En = "Swedish noble families"; Ja = "スウェーデンの貴族"; Status = "exists" }
                    [pscustomobject]@{ En = "Families"; Ja = "氏族"; Status = "exists" }
                )
            }
        }
        'People from Swedish Ingria' {
            return [pscustomobject]@{
                Suggestion = "スウェーデン領イングリア出身の人物"
                Ancestors = @(
                    [pscustomobject]@{ En = "People from Swedish Ingria"; Ja = "スウェーデン領イングリア出身の人物"; Status = "proposal" }
                    [pscustomobject]@{ En = "People from Ingria"; Ja = "イングリアの人物"; Status = "proposal" }
                    [pscustomobject]@{ En = "People by former country subdivision"; Ja = "出身地別の人物"; Status = "exists" }
                )
            }
        }
        default {
            return [pscustomobject]@{
                Suggestion = (Convert-EnglishCategoryToSuggestion -CategoryLine $CategoryLine)
                Ancestors = @()
            }
        }
    }
}

function Get-GenericReferentSuggestion {
    param(
        [string]$Marker,
        [object[]]$GlossaryRows,
        [hashtable]$SourceMap
    )

    if ([string]::IsNullOrWhiteSpace($Marker)) {
        return ""
    }

    $markerNumber = [int]$Marker
    for ($probe = $markerNumber; $probe -ge [Math]::Max($markerNumber - 2, 1); $probe--) {
        $key = ("{0:000}" -f $probe)
        if (-not $SourceMap.ContainsKey($key)) {
            continue
        }

        $sourceText = $SourceMap[$key]
        $links = [regex]::Matches($sourceText, '\[\[([^\|\]]+)(?:\|([^\]]+))?\]\]')
        for ($i = $links.Count - 1; $i -ge 0; $i--) {
            $title = $links[$i].Groups[1].Value.Trim()
            $row = $GlossaryRows | Where-Object { $_.Source -eq $title } | Select-Object -First 1
            if ($null -eq $row) {
                continue
            }

            if (-not [string]::IsNullOrWhiteSpace($row.JaTitle)) {
                return $row.JaTitle
            }

            if (-not [string]::IsNullOrWhiteSpace($row.JaMarkup) -and $row.JaMarkup -match '^\[\[([^\|\]]+)') {
                return $Matches[1]
            }
        }
    }

    return ""
}

function Get-BattleLinkSuggestion {
    param(
        [string]$PlaceName,
        [object[]]$GlossaryRows
    )

    if ([string]::IsNullOrWhiteSpace($PlaceName)) {
        return $null
    }

    foreach ($row in $GlossaryRows) {
        if ([string]::IsNullOrWhiteSpace($row.JaTitle)) {
            continue
        }

        if ($row.JaTitle.Contains($PlaceName) -and $row.JaTitle -match '(戦|攻囲戦|会戦)$') {
            return $row.JaTitle
        }
    }

    return $null
}

function Parse-RefinementNotes {
    param([string]$Path)

    $items = New-Object System.Collections.Generic.List[object]
    if (-not (Test-Path $Path)) {
        return $items
    }

    $current = $null
    foreach ($line in (Get-Content -Path $Path -Encoding UTF8)) {
        if ($line -match '^- line:\s*(\d+)\s*$') {
            $current = [pscustomobject]@{
                Marker = $Matches[1]
                Focus = ""
                Source = ""
                Reason = ""
                LinkTarget = ""
                LinkAction = ""
                Proposals = New-Object System.Collections.Generic.List[string]
            }
            $items.Add($current)
            continue
        }

        if ($null -eq $current) {
            continue
        }

        if ($line -match '^\s+- focus:\s*(.+)$') {
            $current.Focus = $Matches[1].Trim().Trim('`')
            continue
        }
        if ($line -match '^\s+- source:\s*(.+)$') {
            $current.Source = $Matches[1].Trim().Trim('`')
            continue
        }
        if ($line -match '^\s+- reason:\s*(.+)$') {
            $current.Reason = $Matches[1].Trim()
            continue
        }
        if ($line -match '^\s+- link target:\s*(.+)$') {
            $current.LinkTarget = $Matches[1].Trim().Trim('`')
            continue
        }
        if ($line -match '^\s+- link action:\s*(.+)$') {
            $current.LinkAction = $Matches[1].Trim()
            continue
        }
        if ($line -match '^\s+- proposal:\s*(.+)$') {
            $current.Proposals.Add($Matches[1].Trim().Trim('`'))
            continue
        }
    }

    return $items
}

$layout = Ensure-ArticleLayout -ArticleDir $ArticleDir
$resolvedArticleDir = $layout.Root
$translationPath = $layout.Translation.Final
$draftAlertsPath = $layout.Translation.Alerts
$reviewPath = $layout.Refinement.Review
$refinedEditPath = $layout.Refinement.Edit
$metadataPath = $layout.Metadata
$sourceLinedPath = $layout.Source.Lined
$glossaryInventoryPath = $layout.Glossary.Inventory
$refinementNotesPath = Join-Path $layout.RefinementDir "refinement_notes.md"

if (-not (Test-Path $translationPath)) {
    throw "translation.wiki not found: $translationPath"
}

if (-not (Test-Path $refinedEditPath)) {
    Copy-Item -LiteralPath $translationPath -Destination $refinedEditPath -Force
}

$translationLines = Get-Content -Path $translationPath -Encoding UTF8
$refinedLines = Get-Content -Path $refinedEditPath -Encoding UTF8
$sourceLinedMap = @{}
if (Test-Path $sourceLinedPath) {
    foreach ($line in (Get-Content -Path $sourceLinedPath -Encoding UTF8)) {
        if ($line -match '^\[-(\d{3})-\](.*)$') {
            $sourceLinedMap[$Matches[1]] = $Matches[2].Trim()
        }
    }
}

$glossaryRows = @()
if (Test-Path $glossaryInventoryPath) {
    $glossaryRows = Import-Csv -Path $glossaryInventoryPath -Encoding UTF8
}

$articleTitle = if (Test-Path $metadataPath) {
    (Get-Content -Path $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json).title
}
else {
    Split-Path -Leaf $resolvedArticleDir
}

$builder = [System.Text.StringBuilder]::new()
[void]$builder.AppendLine(("# Refinement Review for {0}" -f $articleTitle))
[void]$builder.AppendLine("")
[void]$builder.AppendLine('`translation.wiki` を壊さずに改善案を検討する段階です。')
[void]$builder.AppendLine("")
[void]$builder.AppendLine("- ここで扱うのは翻訳記事として自然にするための追加改善だけです。")
[void]$builder.AppendLine("- 原文にない事実の追加や、出典のない拡張は行いません。")
[void]$builder.AppendLine('- 承認後は `refined_edit.wiki` を編集対象にし、最終成果物は `refined_translation.wiki` に出します。')
[void]$builder.AppendLine("")
[void]$builder.AppendLine("## Proposed Improvements")
[void]$builder.AppendLine("")

if (Test-Path $draftAlertsPath) {
    $draftAlerts = Get-Content -Path $draftAlertsPath -Raw -Encoding UTF8
    $manualNotes = [regex]::Match($draftAlerts, '## Manual Notes\s*(?<body>[\s\S]*)$')
    $genericReferents = [regex]::Match($draftAlerts, '## Generic Referents\s*(?<body>[\s\S]*?)(?:\r?\n## |\z)')

    if ($manualNotes.Success -and -not [string]::IsNullOrWhiteSpace($manualNotes.Groups["body"].Value.Trim())) {
        $manualItems = Parse-DraftAlertBullets -Body $manualNotes.Groups["body"].Value.Trim()
        if ($manualItems.Count -gt 0) {
            [void]$builder.AppendLine("### Term Checks")
            [void]$builder.AppendLine("")

            foreach ($item in $manualItems) {
                if ([string]::IsNullOrWhiteSpace($item.Marker)) {
                    [void]$builder.AppendLine($item.Headline)
                    foreach ($detail in $item.Details) {
                        [void]$builder.AppendLine($detail)
                    }
                    continue
                }

                $refinedLineNo = Find-RefinedLineNumber -Lines $refinedLines -Needle $item.Headline
                $sourceText = if ($sourceLinedMap.ContainsKey($item.Marker)) { $sourceLinedMap[$item.Marker] } else { "" }
                $currentText = if ($null -ne $refinedLineNo) { $refinedLines[$refinedLineNo - 1].Trim() } else { "" }
                $sourceTerm = Get-IndentedField -Details $item.Details -FieldName "source term"
                $confidence = Get-IndentedField -Details $item.Details -FieldName "confidence"
                $rationale = Get-IndentedField -Details $item.Details -FieldName "rationale"
                $evidence = Get-IndentedField -Details $item.Details -FieldName "evidence"
                $lineLabel = if ($null -ne $refinedLineNo) { ("{0:000}" -f $refinedLineNo) } else { "not found" }
                $sourceSnippet = Get-TermSnippet -Text $sourceText -Needle $sourceTerm
                $currentSnippet = Get-TermSnippet -Text $currentText -Needle $item.Headline

                [void]$builder.AppendLine(('- refined_edit line {0}: `{1}`' -f $lineLabel, $item.Headline))
                if (-not [string]::IsNullOrWhiteSpace($sourceTerm)) {
                    [void]$builder.AppendLine(('  原語: `{0}`' -f $sourceTerm))
                }
                if (-not [string]::IsNullOrWhiteSpace($confidence)) {
                    [void]$builder.AppendLine(('  確度: `{0}`' -f $confidence))
                }
                if (-not [string]::IsNullOrWhiteSpace($rationale)) {
                    [void]$builder.AppendLine(("  要確認理由: {0}" -f $rationale))
                }
                if (-not [string]::IsNullOrWhiteSpace($evidence)) {
                    [void]$builder.AppendLine(("  根拠: {0}" -f $evidence))
                }
                if (-not [string]::IsNullOrWhiteSpace($sourceSnippet)) {
                    [void]$builder.AppendLine(("  原文: {0}" -f $sourceSnippet))
                }
                if (-not [string]::IsNullOrWhiteSpace($currentSnippet)) {
                    [void]$builder.AppendLine(("  現在の訳文: {0}" -f $currentSnippet))
                }

                foreach ($detail in $item.Details) {
                    if ($detail -match '^\s*-\s*(source term|confidence|rationale|evidence):') {
                        continue
                    }
                    [void]$builder.AppendLine(("  注記: {0}" -f $detail.Trim()))
                }

                [void]$builder.AppendLine("")
            }
        }
    }

    [void]$builder.AppendLine("### Explicit Name Suggestions")
    [void]$builder.AppendLine("")
    if ($genericReferents.Success -and $genericReferents.Groups["body"].Value.Trim() -notmatch '^検出なし。?$') {
        $referentItems = Parse-DraftAlertBullets -Body $genericReferents.Groups["body"].Value.Trim()
        if ($referentItems.Count -gt 0) {
            foreach ($item in $referentItems) {
                if ([string]::IsNullOrWhiteSpace($item.Marker)) {
                    continue
                }

                $headlineText = Remove-MarkerPrefix -Line $item.Headline
                $refinedLineNo = Find-RefinedLineNumber -Lines $refinedLines -Needle $headlineText
                $currentText = if ($null -ne $refinedLineNo) { $refinedLines[$refinedLineNo - 1].Trim() } else { $headlineText }
                $proposal = Get-GenericReferentSuggestion -Marker $item.Marker -GlossaryRows $glossaryRows -SourceMap $sourceLinedMap
                $lineLabel = if ($null -ne $refinedLineNo) { ("{0:000}" -f $refinedLineNo) } else { "not found" }

                [void]$builder.AppendLine(("- refined_edit line {0}: {1}" -f $lineLabel, $currentText))
                [void]$builder.AppendLine("  理由: 脱文脈で読むと被指示対象が曖昧になりやすいため、固有名詞化候補を出しています。")
                if (-not [string]::IsNullOrWhiteSpace($proposal)) {
                    [void]$builder.AppendLine(('  提案: `{0}` を明示して書き換える案を検討。' -f $proposal))
                }
                else {
                    [void]$builder.AppendLine("  提案: 近傍文脈から自動で候補を確定できませんでした。")
                }
                [void]$builder.AppendLine("")
            }
        }
    }
    else {
        [void]$builder.AppendLine("固有名詞化した方がよい一般名詞参照は、現時点では検出していません。")
        [void]$builder.AppendLine("")
    }
}

$roleReferentMatches = New-Object System.Collections.Generic.List[object]
for ($i = 0; $i -lt $translationLines.Count; $i++) {
    $line = $translationLines[$i].Trim()
    if ($line -match '(?<![一-龯ぁ-んァ-ン])(王|将軍|提督|司令官)(が|は|を|に|と)') {
        $roleReferentMatches.Add([pscustomobject]@{
            Line = $i + 1
            Text = $line
        })
    }
}

if ($roleReferentMatches.Count -gt 0) {
    [void]$builder.AppendLine("### Role Referents Still Present")
    [void]$builder.AppendLine("")
    foreach ($match in $roleReferentMatches) {
        [void]$builder.AppendLine(("- refined_edit line {0}: {1}" -f ("{0:000}" -f $match.Line), $match.Text))
        [void]$builder.AppendLine("  理由: 固有名詞へ置換できるなら、人間の比較と検証がしやすくなります。")
    }
    [void]$builder.AppendLine("")
}

$translationQualitySuggestions = @(Parse-RefinementNotes -Path $refinementNotesPath)
if ($translationQualitySuggestions.Count -gt 0) {
    [void]$builder.AppendLine("### Translation Quality Suggestions")
    [void]$builder.AppendLine("")
    foreach ($suggestion in $translationQualitySuggestions) {
        $lineNumber = [int]$suggestion.Marker
        $currentLine = if ($lineNumber -gt 0 -and $lineNumber -le $refinedLines.Count) { $refinedLines[$lineNumber - 1].Trim() } else { "" }
        $focusText = if (-not [string]::IsNullOrWhiteSpace($suggestion.Focus)) { $suggestion.Focus } else { $currentLine }
        $currentSnippet = Get-TermSnippet -Text $currentLine -Needle $focusText

        [void]$builder.AppendLine(('- refined_edit line {0}: `{1}`' -f ("{0:000}" -f $lineNumber), $focusText))
        if (-not [string]::IsNullOrWhiteSpace($suggestion.Source)) {
            [void]$builder.AppendLine(('  原文: `{0}`' -f $suggestion.Source))
        }
        if (-not [string]::IsNullOrWhiteSpace($currentSnippet)) {
            [void]$builder.AppendLine(("  現在の訳文: {0}" -f $currentSnippet))
        }
        [void]$builder.AppendLine(("  理由: {0}" -f $suggestion.Reason))
        if (-not [string]::IsNullOrWhiteSpace($suggestion.LinkTarget)) {
            [void]$builder.AppendLine(('  リンク対象: `{0}`' -f $suggestion.LinkTarget))
        }
        if (-not [string]::IsNullOrWhiteSpace($suggestion.LinkAction)) {
            [void]$builder.AppendLine(("  リンク判断: {0}" -f $suggestion.LinkAction))
        }
        $proposalIndex = 1
        foreach ($proposal in $suggestion.Proposals) {
            [void]$builder.AppendLine(('  提案{0}: `{1}`' -f $proposalIndex, $proposal))
            $proposalIndex++
        }
        [void]$builder.AppendLine("")
    }
}

$englishCategoryLines = @($translationLines | Where-Object { $_ -match '^\[\[Category:[A-Za-z]' })
if ($englishCategoryLines.Count -gt 0) {
    [void]$builder.AppendLine("### Category Suggestions")
    [void]$builder.AppendLine("")
    [void]$builder.AppendLine("- 日本語カテゴリが未確認のため英語のまま残した項目です。訳例は未検証の機械案です。")
    foreach ($line in $englishCategoryLines) {
        $metadata = Get-CategoryProposalMetadata -CategoryLine $line.Trim()
        $suggestion = $metadata.Suggestion
        [void]$builder.AppendLine(('  - 元カテゴリ: `{0}`' -f $line.Trim()))
        if (-not [string]::IsNullOrWhiteSpace($suggestion)) {
            [void]$builder.AppendLine(('    訳例（未確認）: `{0}`' -f $suggestion))
        }
        else {
            [void]$builder.AppendLine('    訳例（未確認）: まだ出していません。')
        }
        [void]$builder.AppendLine('    理由: 日本語版カテゴリの実在確認はまだしていないため、ここでは訳例だけを出しています。')
        $ancestors = @($metadata.Ancestors)
        if ($ancestors.Count -gt 0) {
            [void]$builder.AppendLine('    上流カテゴリ:')
            foreach ($ancestor in $ancestors) {
                [void]$builder.AppendLine(('      - EN `{0}` -> JA案 `{1}` [{2}]' -f $ancestor.En, $ancestor.Ja, $ancestor.Status))
            }
        }
        [void]$builder.AppendLine('    確度: `low`')
    }
    [void]$builder.AppendLine("")
}

if ($builder.ToString() -notmatch '### ') {
    [void]$builder.AppendLine("提案なし。")
    [void]$builder.AppendLine("")
}

[void]$builder.AppendLine("## Human Approval")
[void]$builder.AppendLine("")
[void]$builder.AppendLine('- [ ] `translation.wiki` は固定成果物として残す')
[void]$builder.AppendLine('- [ ] 提案された refinement を検討してよい')
[void]$builder.AppendLine('- [ ] 承認後は `refined_edit.wiki` を編集対象にする')

Set-Content -Path $reviewPath -Value $builder.ToString() -Encoding UTF8
Write-Output ("Generated refinement review: {0}" -f $reviewPath)
