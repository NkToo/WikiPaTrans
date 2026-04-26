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
$sourcePath = $layout.Source.Original
$linedPath = $layout.Source.Lined
$draftPath = $layout.Translation.Draft
$editPath = $layout.Translation.Edit

if (-not (Test-Path $sourcePath)) {
    throw "original.wiki not found: $sourcePath"
}

if (Test-Path $metadataPath) {
    $metadata = Get-Content -Path $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json
    if (-not $metadata.glossary_ready) {
        throw "Glossary is not marked ready in metadata.json"
    }
    if ($null -eq $metadata.PSObject.Properties["glossary_review_completed"] -or -not $metadata.glossary_review_completed) {
        throw "Human glossary approval has not been recorded. Run Approve-GlossaryReview.ps1 after review."
    }
}

$text = Get-Content -Path $sourcePath -Raw -Encoding UTF8
$text = [regex]::Replace($text, '\{\{Short description\|.*?\}\}\r?\n?', '', 'IgnoreCase,Singleline')
$text = [regex]::Replace($text, '\{\{Authority control\}\}\r?\n?', '', 'IgnoreCase')

$rawLines = $text -split "\r?\n"
$lines = New-Object System.Collections.Generic.List[string]
$inRefBlock = $false
$refBuffer = ""

foreach ($rawLine in $rawLines) {
    if ($inRefBlock) {
        $separator = if ([string]::IsNullOrWhiteSpace($refBuffer) -or [string]::IsNullOrWhiteSpace($rawLine)) { "" } else { " " }
        $refBuffer = ($refBuffer + $separator + $rawLine.Trim())

        if ($rawLine -match '</ref>') {
            $lines.Add($refBuffer)
            $refBuffer = ""
            $inRefBlock = $false
        }
        continue
    }

    if ($rawLine -match '<ref[^>]*>' -and $rawLine -notmatch '</ref>') {
        $refBuffer = $rawLine.Trim()
        $inRefBlock = $true
        continue
    }

    $lines.Add($rawLine)
}

if ($inRefBlock -and -not [string]::IsNullOrWhiteSpace($refBuffer)) {
    $lines.Add($refBuffer)
}

$marker = 1
$output = New-Object System.Collections.Generic.List[string]

foreach ($line in $lines) {
    if ([string]::IsNullOrWhiteSpace($line)) {
        $output.Add(("[+{0:000}+]" -f $marker))
        $marker++
        continue
    }

    if ($line -match '^(=+|\||\*|#|:|;|\{\{|\}\}|\[\[File:|\[\[Image:|<ref|</ref>|<!--)') {
        $output.Add(("[-{0:000}-]{1}" -f $marker, $line))
        $marker++
        continue
    }

    $segments = [regex]::Split($line, '(?<=[\.\!\?。])\s+')
    foreach ($segment in $segments) {
        if ([string]::IsNullOrWhiteSpace($segment)) {
            continue
        }
        $output.Add(("[-{0:000}-]{1}" -f $marker, $segment))
        $marker++
    }
}

$joined = [string]::Join([Environment]::NewLine, $output)
Set-Content -Path $linedPath -Value $joined -Encoding UTF8
Copy-Item $linedPath $draftPath -Force
Copy-Item $draftPath $editPath -Force

if (Test-Path $metadataPath) {
    $metadata = Get-Content -Path $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json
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
    $metadata.status = "translation_workspace_prepared"
    $metadata | ConvertTo-Json -Depth 5 | Set-Content -Path $metadataPath -Encoding UTF8
}

Write-Output ("Prepared translation workspace in: {0}" -f $resolvedArticleDir)
