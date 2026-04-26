param(
    [Parameter(Mandatory = $true)]
    [string]$ArticleDir
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "ArticleLayout.ps1")

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$generateScript = Join-Path $scriptRoot "Generate-GlossaryFiles.ps1"
$testScript = Join-Path $scriptRoot "Test-GlossaryCoverage.ps1"
$layout = Ensure-ArticleLayout -ArticleDir $ArticleDir
$resolvedArticleDir = $layout.Root

if (-not (Test-Path $layout.Glossary.Inventory)) {
    throw "glossary_inventory.csv not found: $resolvedArticleDir"
}

& $generateScript -ArticleDir $resolvedArticleDir
& $testScript -ArticleDir $resolvedArticleDir -RequireReady

Write-Output ("Glossary workflow completed. Review files are ready in: {0}" -f $resolvedArticleDir)
