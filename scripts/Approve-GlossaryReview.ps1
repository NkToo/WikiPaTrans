param(
    [Parameter(Mandatory = $true)]
    [string]$ArticleDir
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "ArticleLayout.ps1")

$layout = Ensure-ArticleLayout -ArticleDir $ArticleDir
$resolvedArticleDir = $layout.Root
$metadataPath = $layout.Metadata
$reviewPath = $layout.Glossary.Review

if (-not (Test-Path $metadataPath)) {
    throw "metadata.json not found: $metadataPath"
}

if (-not (Test-Path $reviewPath)) {
    throw "glossary_review.md not found: $reviewPath"
}

$metadata = Get-Content -Path $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json

if (-not $metadata.glossary_ready) {
    throw "Glossary is not yet marked ready."
}

$metadata.glossary_review_completed = $true
$metadata.glossary_review_completed_at = (Get-Date).ToString("s")
$metadata.status = "glossary_human_approved"
$metadata | ConvertTo-Json -Depth 5 | Set-Content -Path $metadataPath -Encoding UTF8

Write-Output ("Recorded human glossary approval for: {0}" -f $resolvedArticleDir)
