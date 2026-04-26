param(
    [Parameter(Mandatory = $true)]
    [string]$ArticleDir
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Add-Type -AssemblyName System.Web
. (Join-Path $PSScriptRoot "ArticleLayout.ps1")

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$getWikiScript = Join-Path $scriptRoot "Get-WikipediaPage.ps1"
$layout = Ensure-ArticleLayout -ArticleDir $ArticleDir
$resolvedArticleDir = $layout.Root
$originalPath = $layout.Source.Original
$outputPath = $layout.Glossary.Inventory
$metadataPath = $layout.Metadata

function Get-PatternBasedJaTitle {
    param(
        [Parameter(Mandatory = $true)]
        [string]$EnglishTitle
    )

    if ($EnglishTitle -match '^Siege of (.+)$') {
        return [pscustomobject]@{
            JaTitle  = ("{0}包囲戦" -f $Matches[1].Trim())
            Evidence = "pattern-based military naming rule: Siege of X -> X包囲戦"
            Notes    = "deterministic style fallback for missing ja article"
        }
    }

    if ($EnglishTitle -match '^Battle of (.+)$') {
        return [pscustomobject]@{
            JaTitle  = ("{0}の戦い" -f $Matches[1].Trim())
            Evidence = "pattern-based military naming rule: Battle of X -> Xの戦い"
            Notes    = "deterministic style fallback for missing ja article"
        }
    }

    return $null
}

if (-not (Test-Path $originalPath)) {
    throw "original.wiki not found: $originalPath"
}

$content = Get-Content -Path $originalPath -Raw -Encoding UTF8
$pattern = '\[\[([^\|\]]+)(?:\|([^\]]+))?\]\]'
$matches = [regex]::Matches($content, $pattern)

$orderedLinks = New-Object System.Collections.Generic.List[object]
$seen = @{}

if (Test-Path $metadataPath) {
    $metadata = Get-Content -Path $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($metadata.title -and -not $seen.ContainsKey($metadata.title)) {
        $seen[$metadata.title] = $true
        $orderedLinks.Add([pscustomobject]@{
                Source = [string]$metadata.title
                Label  = ""
            })
    }
}

foreach ($match in $matches) {
    $rawTarget = $match.Groups[1].Value.Trim()
    $label = if ($match.Groups[2].Success) { $match.Groups[2].Value.Trim() } else { "" }

    if ($rawTarget -match '^:?(?i)(File|Image|Category|Media):') {
        continue
    }

    if (-not $seen.ContainsKey($rawTarget)) {
        $seen[$rawTarget] = $true
        $orderedLinks.Add([pscustomobject]@{
                Source = $rawTarget
                Label  = $label
            })
    }
}

$results = foreach ($link in $orderedLinks) {
    $enTitle = $link.Source
    $jaTitle = ""
    $issue = ""
    $status = "blocked"
    $needsHumanReview = "no"
    $evidence = ""
    $notes = ""

    try {
        $langlink = & $getWikiScript -Title $enTitle -Lang "en" -Mode "langlinks" -TargetLang "ja" 2>$null
        if ($LASTEXITCODE -eq 0 -and $langlink -and $langlink -ne "NO_LANGLINK") {
            $jaTitle = $langlink.Trim()
            $status = "ready"
            $evidence = "langlink matched directly"
        }
        else {
            $patternSuggestion = Get-PatternBasedJaTitle -EnglishTitle $enTitle
            if ($null -ne $patternSuggestion) {
                $jaTitle = $patternSuggestion.JaTitle
                $status = "ready"
                $evidence = $patternSuggestion.Evidence
                $notes = $patternSuggestion.Notes
            }
            else {
                $status = "needs_human_review"
                $needsHumanReview = "yes"
                $evidence = "no direct ja langlink found; agent must research or propose markup"
            }
        }
    }
    catch {
        $status = "needs_human_review"
        $needsHumanReview = "yes"
        $issue = "LOOKUP_FAILED"
        $evidence = "source lookup failed"
        $notes = $_.Exception.Message
    }

    $jaMarkup = if ($jaTitle) { "[[$jaTitle]]" } else { "【TO_RESEARCH】" }

    [pscustomobject]@{
        Source           = $link.Source
        Label            = $link.Label
        EnTitle          = $enTitle
        JaTitle          = $jaTitle
        JaMarkup         = $jaMarkup
        Status           = $status
        NeedsHumanReview = $needsHumanReview
        Issue            = $issue
        Evidence         = $evidence
        Notes            = $notes
    }
}

$results | Export-Csv -Path $outputPath -NoTypeInformation -Encoding UTF8
Write-Output ("Glossary inventory written: {0}" -f $outputPath)
