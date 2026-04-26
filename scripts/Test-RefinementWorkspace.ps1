param(
    [Parameter(Mandatory = $true)]
    [string]$ArticleDir,

    [string]$ReviewFile = "refined_edit.wiki"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "ArticleLayout.ps1")

$layout = Ensure-ArticleLayout -ArticleDir $ArticleDir
$reviewPath = Resolve-ArticleFilePath -Layout $layout -PathOrName $ReviewFile

if (-not (Test-Path $reviewPath)) {
    throw "Review file not found: $reviewPath"
}

$reviewText = Get-Content -Path $reviewPath -Raw -Encoding UTF8
if ($reviewText -match '【TO_RESEARCH】|【未定義|【要') {
    throw "Unresolved placeholder remains in refinement review file."
}

if ($reviewText -match '\[\+(\d{3})\+\]|\[-(\d{3})-\]') {
    throw "Line markers remain in refinement review file."
}

Write-Output "Refinement workspace validation passed."
