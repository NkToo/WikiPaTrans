param(
    [Parameter(Mandatory = $true)]
    [string]$ArticleDir,

    [string]$SourceFile = "original_lined.wiki",

    [string]$ReviewFile = "edit.wiki"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "ArticleLayout.ps1")
. (Join-Path $PSScriptRoot "SectionHeadings.ps1")

$layout = Ensure-ArticleLayout -ArticleDir $ArticleDir
$sourcePath = Resolve-ArticleFilePath -Layout $layout -PathOrName $SourceFile
$reviewPath = Resolve-ArticleFilePath -Layout $layout -PathOrName $ReviewFile

if (-not (Test-Path $sourcePath)) {
    throw "Source file not found: $sourcePath"
}

if (-not (Test-Path $reviewPath)) {
    throw "Review file not found: $reviewPath"
}

$sourceMarkers = Get-Content -Path $sourcePath -Encoding UTF8 | Where-Object { $_ -match '^\[(?:\+|-)\d{3}(?:\+|-)\]' } | ForEach-Object {
    if ($_ -match '^(\[(?:\+|-)\d{3}(?:\+|-)\])') { $Matches[1] }
}

$reviewMarkers = Get-Content -Path $reviewPath -Encoding UTF8 | Where-Object { $_ -match '^\[(?:\+|-)\d{3}(?:\+|-)\]' } | ForEach-Object {
    if ($_ -match '^(\[(?:\+|-)\d{3}(?:\+|-)\])') { $Matches[1] }
}

if ($sourceMarkers.Count -ne $reviewMarkers.Count) {
    throw "Marker count mismatch between source and review files."
}

for ($i = 0; $i -lt $sourceMarkers.Count; $i++) {
    if ($sourceMarkers[$i] -ne $reviewMarkers[$i]) {
        throw ("Marker mismatch at index {0}: {1} != {2}" -f $i, $sourceMarkers[$i], $reviewMarkers[$i])
    }
}

$reviewText = Get-Content -Path $reviewPath -Raw -Encoding UTF8
if ($reviewText -match '【TO_RESEARCH】|【未定義|【要') {
    throw "Unresolved placeholder remains in review file."
}

$reviewTextForHeadingCheck = [regex]::Replace($reviewText, '(?m)^\[(?:\+|-)\d{3}(?:\+|-)\]', '')
$englishHeadings = @(Find-EnglishStandardSectionHeadings -Text $reviewTextForHeadingCheck)
if ($englishHeadings.Count -gt 0) {
    throw ("English standard section headings remain in review file: {0}" -f ($englishHeadings -join ", "))
}

Write-Output "Translation workspace validation passed."
