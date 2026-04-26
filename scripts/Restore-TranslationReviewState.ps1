param(
    [Parameter(Mandatory = $true)]
    [string]$ArticleDir
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "ArticleLayout.ps1")

$layout = Ensure-ArticleLayout -ArticleDir $ArticleDir
$resolvedArticleDir = $layout.Root

if (-not (Test-Path $layout.Metadata)) {
    throw "metadata.json not found: $($layout.Metadata)"
}

if (-not (Test-Path $layout.Translation.Edit)) {
    throw "translation/edit.wiki not found: $($layout.Translation.Edit)"
}

$targets = @(
    $layout.Translation.Final,
    $layout.Refinement.Review,
    $layout.Refinement.Edit,
    $layout.Refinement.Final
)

foreach ($target in $targets) {
    if (-not [string]::IsNullOrWhiteSpace($target) -and (Test-Path $target)) {
        $resolvedTarget = [System.IO.Path]::GetFullPath($target)
        if (-not $resolvedTarget.StartsWith($resolvedArticleDir, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "Refusing to remove path outside article directory: $resolvedTarget"
        }

        Remove-Item -LiteralPath $resolvedTarget -Force
    }
}

$metadata = Get-Content -Path $layout.Metadata -Raw -Encoding UTF8 | ConvertFrom-Json
$metadata.status = "translation_workspace_prepared"
$metadata.translation_ready = $true
if ($null -eq $metadata.PSObject.Properties["translation_review_completed"]) {
    $metadata | Add-Member -NotePropertyName translation_review_completed -NotePropertyValue $false
}
else {
    $metadata.translation_review_completed = $false
}
if ($null -eq $metadata.PSObject.Properties["translation_review_completed_at"]) {
    $metadata | Add-Member -NotePropertyName translation_review_completed_at -NotePropertyValue ""
}
else {
    $metadata.translation_review_completed_at = ""
}
$metadata.finalized = $false
$metadata.refinement_ready = $false
$metadata.refinement_review_completed = $false
$metadata.refinement_review_completed_at = ""
$metadata.refined_finalized = $false
$metadata | ConvertTo-Json -Depth 5 | Set-Content -Path $layout.Metadata -Encoding UTF8

Write-Output ("Restored translation review state: {0}" -f $resolvedArticleDir)
