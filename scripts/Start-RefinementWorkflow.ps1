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
$translationPath = $layout.Translation.Final
$refinedEditPath = $layout.Refinement.Edit
$refinementNotesPath = Join-Path $layout.RefinementDir "refinement_notes.md"
$refinementNotesTemplate = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "..\templates\article\refinement_notes.md"))
$generateScript = Join-Path $PSScriptRoot "Generate-RefinementReview.ps1"

if (-not (Test-Path $translationPath)) {
    throw "translation.wiki not found: $translationPath"
}

if (Test-Path $metadataPath) {
    $metadata = Get-Content -Path $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($null -eq $metadata.PSObject.Properties["finalized"] -or -not $metadata.finalized) {
        throw "translation.wiki is not yet finalized in metadata.json"
    }
}

& $generateScript -ArticleDir $resolvedArticleDir

if (-not (Test-Path $refinedEditPath)) {
    Copy-Item -LiteralPath $translationPath -Destination $refinedEditPath -Force
}

if (-not (Test-Path $refinementNotesPath)) {
    Copy-Item -LiteralPath $refinementNotesTemplate -Destination $refinementNotesPath -Force
}

if (Test-Path $metadataPath) {
    $metadata = Get-Content -Path $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($null -eq $metadata.PSObject.Properties["refinement_ready"]) {
        $metadata | Add-Member -NotePropertyName refinement_ready -NotePropertyValue $true
        $metadata | Add-Member -NotePropertyName refinement_review_completed -NotePropertyValue $false
        $metadata | Add-Member -NotePropertyName refinement_review_completed_at -NotePropertyValue ""
        $metadata | Add-Member -NotePropertyName refined_finalized -NotePropertyValue $false
    }
    else {
        $metadata.refinement_ready = $true
        $metadata.refinement_review_completed = $false
        $metadata.refinement_review_completed_at = ""
        $metadata.refined_finalized = $false
    }
    $metadata.status = "refinement_workspace_prepared"
    $metadata | ConvertTo-Json -Depth 5 | Set-Content -Path $metadataPath -Encoding UTF8
}

Write-Output ("Refinement workflow started for: {0}" -f $resolvedArticleDir)
