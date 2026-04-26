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

if (-not (Test-Path $layout.Glossary.Inventory)) {
    throw "glossary_inventory.csv not found: $($layout.Glossary.Inventory)"
}

if (-not (Test-Path $layout.Glossary.Glossary)) {
    throw "glossary.md not found: $($layout.Glossary.Glossary)"
}

if (-not (Test-Path $layout.Glossary.Review)) {
    throw "glossary_review.md not found: $($layout.Glossary.Review)"
}

$targets = @(
    $layout.Source.Lined,
    $layout.Translation.Draft,
    $layout.Translation.Edit,
    $layout.Translation.Alerts,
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
$metadata.status = "glossary_ready_pending_human_review"
$metadata.glossary_ready = $true
$metadata.glossary_review_completed = $false
$metadata.glossary_review_completed_at = ""
$metadata.translation_ready = $false
$metadata.translation_review_completed = $false
$metadata.translation_review_completed_at = ""
$metadata.finalized = $false
$metadata.refinement_ready = $false
$metadata.refinement_review_completed = $false
$metadata.refinement_review_completed_at = ""
$metadata.refined_finalized = $false
$metadata | ConvertTo-Json -Depth 5 | Set-Content -Path $layout.Metadata -Encoding UTF8

Write-Output ("Restored glossary review state: {0}" -f $resolvedArticleDir)
