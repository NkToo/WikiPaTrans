param(
    [Parameter(Mandatory = $true)]
    [string]$Title
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "ArticleLayout.ps1")

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$initializeScript = Join-Path $scriptRoot "Initialize-Article.ps1"
$buildInventoryScript = Join-Path $scriptRoot "Build-GlossaryInventory.ps1"

function Get-ArticleSlug {
    param([Parameter(Mandatory = $true)][string]$ArticleTitle)

    return ($ArticleTitle -replace ' ', '_')
}

$articlesRoot = [System.IO.Path]::GetFullPath((Join-Path $scriptRoot "..\\articles"))
$slug = Get-ArticleSlug -ArticleTitle $Title
$articleDir = Join-Path $articlesRoot $slug

& $initializeScript -Title $Title
$layout = Ensure-ArticleLayout -ArticleDir $articleDir

if (-not (Test-Path $layout.Source.Original)) {
    throw "Initialization did not produce original.wiki at: $articleDir"
}

& $buildInventoryScript -ArticleDir $articleDir

Write-Output ("Glossary workflow started for: {0}" -f $articleDir)
