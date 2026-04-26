param(
    [Parameter(Mandatory = $true)]
    [string]$ArticleDir,

    [string]$InputFile = "refined_edit.wiki",

    [string]$OutputFile = "refined_translation.wiki"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "ArticleLayout.ps1")
. (Join-Path $PSScriptRoot "SectionHeadings.ps1")
. (Join-Path $PSScriptRoot "SortKey.ps1")
. (Join-Path $PSScriptRoot "PublishSummary.ps1")

$layout = Ensure-ArticleLayout -ArticleDir $ArticleDir
$resolvedArticleDir = $layout.Root
$inputPath = Resolve-ArticleFilePath -Layout $layout -PathOrName $InputFile
$outputPath = Resolve-ArticleFilePath -Layout $layout -PathOrName $OutputFile
$publishSummaryPath = $layout.Translation.PublishSummary
$metadataPath = $layout.Metadata
$inventoryPath = $layout.Glossary.Inventory
$getWikiScript = Join-Path $PSScriptRoot "Get-WikipediaPage.ps1"

if (-not (Test-Path $inputPath)) {
    throw "Input file not found: $inputPath"
}

if (Test-Path $metadataPath) {
    $metadata = Get-Content -Path $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($null -eq $metadata.PSObject.Properties["refinement_review_completed"] -or -not $metadata.refinement_review_completed) {
        throw "Human refinement approval has not been recorded."
    }
}

function Get-JaCategoryName {
    param(
        [Parameter(Mandatory = $true)]
        [string]$EnglishCategoryName
    )

    $categoryTitle = "Category:$EnglishCategoryName"
    try {
        $langlink = & $getWikiScript -Title $categoryTitle -Lang "en" -Mode "langlinks" -TargetLang "ja" 2>$null
        if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($langlink) -or $langlink -eq "NO_LANGLINK") {
            return ""
        }

        $jaCategory = $langlink.Trim()
        $jaCategory = $jaCategory -replace '^(Category|カテゴリ):', ''
        return $jaCategory.Trim()
    }
    catch {
        return ""
    }
}

$text = Get-Content -Path $inputPath -Raw -Encoding UTF8
if ($text -match '【TO_RESEARCH】|【未定義|【要') {
    throw "Unresolved placeholder remains in refined_edit.wiki."
}

$text = Convert-StandardSectionHeadingsToJapanese -Text $text

$categoryCache = @{}
$localizedLines = New-Object System.Collections.Generic.List[string]
foreach ($line in ($text -split "\r?\n")) {
    if ($line -match '^\[\[Category:(.+?)\]\]$') {
        $body = $Matches[1]
        $categoryName = $body
        $sortKey = ""
        if ($body -match '^(.+?)\|(.+)$') {
            $categoryName = $Matches[1]
            $sortKey = $Matches[2]
        }

        if (-not $categoryCache.ContainsKey($categoryName)) {
            $categoryCache[$categoryName] = Get-JaCategoryName -EnglishCategoryName $categoryName
        }

        $jaCategoryName = $categoryCache[$categoryName]
        if (-not [string]::IsNullOrWhiteSpace($jaCategoryName)) {
            $line = if ([string]::IsNullOrWhiteSpace($sortKey)) {
                "[[Category:$jaCategoryName]]"
            }
            else {
                "[[Category:$jaCategoryName|$sortKey]]"
            }
        }
    }

    $localizedLines.Add($line)
}
$text = [string]::Join("`r`n", $localizedLines)

if (Test-Path $metadataPath) {
    $metadata = Get-Content -Path $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json
    $primaryTitle = Get-PrimaryJaTitle -Metadata $metadata -InventoryPath $inventoryPath -FallbackText $text
    $sortKey = Get-JapaneseDefaultSort -JaTitle $primaryTitle -PersonStyle:(Test-PersonArticle -Text $text)
    if (-not [string]::IsNullOrWhiteSpace($sortKey)) {
        $text = Set-DefaultSortLine -Text $text -SortKey $sortKey
    }
}

Set-Content -Path $outputPath -Value $text -Encoding UTF8

if (Test-Path $metadataPath) {
    $metadata = Get-Content -Path $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json
    $publishSummary = Get-PublishSummaryText -Metadata $metadata
    if (-not [string]::IsNullOrWhiteSpace($publishSummary)) {
        Set-Content -Path $publishSummaryPath -Value $publishSummary -Encoding UTF8
    }
    $metadata.refined_finalized = $true
    $metadata.status = "refined_finalized"
    $metadata | ConvertTo-Json -Depth 5 | Set-Content -Path $metadataPath -Encoding UTF8
}

Write-Output ("Finalized refined translation: {0}" -f $outputPath)
