param(
    [Parameter(Mandatory = $true)]
    [string]$ArticleDir
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$prepareScript = Join-Path $scriptRoot "Prepare-TranslationWorkspace.ps1"
$resolvedArticleDir = [System.IO.Path]::GetFullPath($ArticleDir)

& $prepareScript -ArticleDir $resolvedArticleDir

Write-Output ("Translation workflow started for: {0}" -f $resolvedArticleDir)
