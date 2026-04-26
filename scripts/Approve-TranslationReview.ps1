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
$editPath = $layout.Translation.Edit

if (-not (Test-Path $metadataPath)) {
    throw "metadata.json not found: $metadataPath"
}

if (-not (Test-Path $editPath)) {
    throw "translation/edit.wiki not found: $editPath"
}

$metadata = Get-Content -Path $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json

if ($null -eq $metadata.PSObject.Properties["translation_ready"] -or -not $metadata.translation_ready) {
    throw "Translation workspace is not yet marked ready."
}

if ($null -eq $metadata.PSObject.Properties["translation_review_completed"]) {
    $metadata | Add-Member -NotePropertyName translation_review_completed -NotePropertyValue $true
}
else {
    $metadata.translation_review_completed = $true
}

if ($null -eq $metadata.PSObject.Properties["translation_review_completed_at"]) {
    $metadata | Add-Member -NotePropertyName translation_review_completed_at -NotePropertyValue ((Get-Date).ToString("s"))
}
else {
    $metadata.translation_review_completed_at = (Get-Date).ToString("s")
}

$metadata.status = "translation_human_approved"
$metadata | ConvertTo-Json -Depth 5 | Set-Content -Path $metadataPath -Encoding UTF8

Write-Output ("Recorded human translation approval for: {0}" -f $resolvedArticleDir)
