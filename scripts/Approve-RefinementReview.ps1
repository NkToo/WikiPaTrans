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
$reviewPath = $layout.Refinement.Review
$refinedEditPath = $layout.Refinement.Edit

if (-not (Test-Path $metadataPath)) {
    throw "metadata.json not found: $metadataPath"
}

if (-not (Test-Path $reviewPath)) {
    throw "refinement_review.md not found: $reviewPath"
}

if (-not (Test-Path $refinedEditPath)) {
    throw "refined_edit.wiki not found: $refinedEditPath"
}

$metadata = Get-Content -Path $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json

if ($null -eq $metadata.PSObject.Properties["refinement_ready"] -or -not $metadata.refinement_ready) {
    throw "Refinement workspace is not yet marked ready."
}

$metadata.refinement_review_completed = $true
$metadata.refinement_review_completed_at = (Get-Date).ToString("s")
$metadata.status = "refinement_human_approved"
$metadata | ConvertTo-Json -Depth 5 | Set-Content -Path $metadataPath -Encoding UTF8

Write-Output ("Recorded human refinement approval for: {0}" -f $resolvedArticleDir)
