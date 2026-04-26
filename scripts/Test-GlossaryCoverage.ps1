param(
    [Parameter(Mandatory = $true)]
    [string]$ArticleDir,

    [switch]$RequireReady
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "ArticleLayout.ps1")

$layout = Ensure-ArticleLayout -ArticleDir $ArticleDir
$inventoryPath = $layout.Glossary.Inventory
$metadataPath = $layout.Metadata

if (-not (Test-Path $inventoryPath)) {
    throw "glossary_inventory.csv not found: $inventoryPath"
}

$rows = Import-Csv -Path $inventoryPath -Encoding UTF8
$problems = New-Object System.Collections.Generic.List[string]

function Test-HasJapaneseText {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Value
    )

    return $Value -match '[一-龯ぁ-んァ-ヶー々〆ヵヶ]'
}

foreach ($row in $rows) {
    if ([string]::IsNullOrWhiteSpace($row.Source)) {
        $problems.Add("Row with empty Source")
    }

    if ([string]::IsNullOrWhiteSpace($row.JaMarkup)) {
        $problems.Add("Missing JaMarkup for Source=$($row.Source)")
    }

    if ([string]::IsNullOrWhiteSpace($row.Status)) {
        $problems.Add("Missing Status for Source=$($row.Source)")
    }

    if ([string]::IsNullOrWhiteSpace($row.Evidence)) {
        $problems.Add("Missing Evidence for Source=$($row.Source)")
    }

    $hasDirectJaArticle = $row.Evidence -match '^langlink matched directly'
    $hasJapaneseProposal = (-not [string]::IsNullOrWhiteSpace($row.JaTitle)) -and (Test-HasJapaneseText -Value $row.JaTitle)
    $isBlocked = $row.Status -eq "blocked"

    if (-not $hasDirectJaArticle -and -not $isBlocked -and -not $hasJapaneseProposal) {
        $problems.Add("Non-reviewable glossary row remains: Source=$($row.Source), JaTitle=$($row.JaTitle)")
    }

    if ($RequireReady -and $row.Status -ne "ready") {
        $problems.Add("Non-ready row remains: Source=$($row.Source), Status=$($row.Status)")
    }

    if ($RequireReady -and $row.NeedsHumanReview -eq "yes") {
        $problems.Add("Human review flag still present: Source=$($row.Source)")
    }
}

if ($problems.Count -gt 0) {
    $problems | ForEach-Object { Write-Error $_ }
    exit 1
}

if (Test-Path $metadataPath) {
    $metadata = Get-Content -Path $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($RequireReady) {
        $metadata.glossary_ready = $true
        if ($null -eq $metadata.PSObject.Properties["glossary_review_completed"]) {
            $metadata | Add-Member -NotePropertyName glossary_review_completed -NotePropertyValue $false
        }
        if ($null -eq $metadata.PSObject.Properties["glossary_review_completed_at"]) {
            $metadata | Add-Member -NotePropertyName glossary_review_completed_at -NotePropertyValue ""
        }
        $metadata.status = "glossary_ready_pending_human_review"
        $metadata | ConvertTo-Json -Depth 5 | Set-Content -Path $metadataPath -Encoding UTF8
    }
}

Write-Output "Glossary coverage passed."
