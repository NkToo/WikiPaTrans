param(
    [Parameter(Mandatory = $true)]
    [string]$ArticleDir
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "ArticleLayout.ps1")

$layout = Ensure-ArticleLayout -ArticleDir $ArticleDir
$resolvedArticleDir = $layout.Root
$inventoryPath = $layout.Glossary.Inventory
$glossaryPath = $layout.Glossary.Glossary
$reviewPath = $layout.Glossary.Review
$metadataPath = $layout.Metadata

if (-not (Test-Path $inventoryPath)) {
    throw "glossary_inventory.csv not found: $inventoryPath"
}

$rows = Import-Csv -Path $inventoryPath -Encoding UTF8
$metadata = if (Test-Path $metadataPath) { Get-Content -Path $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json } else { $null }
$articleTitle = if ($metadata) { $metadata.title } else { Split-Path -Leaf $resolvedArticleDir }

function Get-HumanTarget {
    param($Row)

    if (-not [string]::IsNullOrWhiteSpace($Row.JaTitle)) {
        return $Row.JaTitle
    }

    return "—"
}

function Get-LinkType {
    param($Row)

    if ($Row.JaMarkup -match '^\{\{仮リンク\|') {
        return "仮"
    }

    if ($Row.JaMarkup -match '^\[\[.+(\|.+)?\]\]$') {
        return "既"
    }

    return "未"
}

function Get-ReviewComment {
    param($Row)

    $type = Get-LinkType -Row $Row
    $comments = New-Object System.Collections.Generic.List[string]

    if (-not [string]::IsNullOrWhiteSpace($Row.Issue)) {
        $comments.Add($Row.Issue)
    }

    if ($type -eq "仮") {
        $comments.Add("仮リンク案")
    }

    if ($Row.Evidence -match 'redirect') {
        $comments.Add("ENリダイレクト")
    }

    if ($comments.Count -eq 0) {
        return ""
    }

    return ($comments | Select-Object -Unique) -join " / "
}

function Add-GlossaryTable {
    param(
        [Parameter(Mandatory = $true)]
        [System.Text.StringBuilder]$Builder,
        [Parameter(Mandatory = $true)]
        $InputRows
    )

    [void]$Builder.AppendLine("| 原文 | 日本語案 | 種別 | コメント |")
    [void]$Builder.AppendLine("| :--- | :--- | :--- | :--- |")

    foreach ($row in $InputRows) {
        $line = "| `[[{0}]]` | {1} | {2} | {3} |" -f `
            $row.Source, `
            (Get-HumanTarget -Row $row), `
            (Get-LinkType -Row $row), `
            (Get-ReviewComment -Row $row)
        [void]$Builder.AppendLine($line)
    }
}

$allBuilder = [System.Text.StringBuilder]::new()
[void]$allBuilder.AppendLine(("# Glossary for {0}" -f $articleTitle))
[void]$allBuilder.AppendLine("")
[void]$allBuilder.AppendLine("本文執筆前に確認する、固有名詞リンク先の一覧です。")
[void]$allBuilder.AppendLine("ここではリンク先タイトルだけを扱い、本文上の表示や言い換えは扱いません。")
[void]$allBuilder.AppendLine("詳細な根拠や実際の wiki 記法は `glossary_inventory.csv` を参照してください。")
[void]$allBuilder.AppendLine("種別: `既`=既存記事 / `仮`=仮リンク案 / `未`=未解決")
[void]$allBuilder.AppendLine("")
Add-GlossaryTable -Builder $allBuilder -InputRows $rows

$reviewRows = $rows | Where-Object {
    $_.NeedsHumanReview -eq "yes" -or
    -not [string]::IsNullOrWhiteSpace($_.Issue) -or
    $_.Status -ne "ready" -or
    $_.Evidence -match 'redirect' -or
    $_.JaMarkup -match '^\{\{仮リンク\|'
}

$reviewBuilder = [System.Text.StringBuilder]::new()
[void]$reviewBuilder.AppendLine(("# Glossary Review for {0}" -f $articleTitle))
[void]$reviewBuilder.AppendLine("")
[void]$reviewBuilder.AppendLine("記事本文へ進めてよいかを判断するための確認用一覧です。")
[void]$reviewBuilder.AppendLine("本文上の表示は扱わず、リンク先タイトルの選定に不安が残る項目だけを載せています。")
[void]$reviewBuilder.AppendLine("種別: `既`=既存記事 / `仮`=仮リンク案 / `未`=未解決")
[void]$reviewBuilder.AppendLine("")

if (-not $reviewRows) {
    [void]$reviewBuilder.AppendLine("要確認項目はありません。")
}
else {
    Add-GlossaryTable -Builder $reviewBuilder -InputRows $reviewRows
}

Set-Content -Path $glossaryPath -Value $allBuilder.ToString() -Encoding UTF8
Set-Content -Path $reviewPath -Value $reviewBuilder.ToString() -Encoding UTF8

Write-Output ("Generated: {0}" -f $glossaryPath)
Write-Output ("Generated: {0}" -f $reviewPath)
