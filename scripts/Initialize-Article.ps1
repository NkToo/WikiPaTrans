param(
    [Parameter(Mandatory = $true)]
    [string]$Title,

    [string]$ArticlesRoot = (Join-Path $PSScriptRoot "..\\articles")
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "ArticleLayout.ps1")

function Get-ArticleSlug {
    param([Parameter(Mandatory = $true)][string]$ArticleTitle)

    return ($ArticleTitle -replace ' ', '_')
}

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$getWikiScript = Join-Path $scriptRoot "Get-WikipediaPage.ps1"
$templatesRoot = [System.IO.Path]::GetFullPath((Join-Path $scriptRoot "..\\templates\\article"))
$resolvedArticlesRoot = [System.IO.Path]::GetFullPath($ArticlesRoot)

$slug = Get-ArticleSlug -ArticleTitle $Title
$articleDir = Join-Path $resolvedArticlesRoot $slug
$layout = Ensure-ArticleLayout -ArticleDir $articleDir

$metadataJson = & $getWikiScript -Title $Title -Lang "en" -Mode "metadata" | ConvertFrom-Json
$content = & $getWikiScript -Title $Title -Lang "en" -Mode "content"

Set-Content -Path $layout.Source.Original -Value $content -Encoding UTF8
Copy-Item (Join-Path $templatesRoot "qa_checklist.md") $layout.Translation.Checklist -Force

$metadata = [ordered]@{
    title             = $metadataJson.Title
    slug              = $slug
    source_url        = $metadataJson.FullUrl
    language          = "en"
    revision_id       = [string]$metadataJson.RevisionId
    fetched_at        = [string]$metadataJson.Timestamp
    status            = "source_frozen"
    glossary_ready    = $false
    glossary_review_completed = $false
    glossary_review_completed_at = ""
    translation_ready = $false
    translation_review_completed = $false
    translation_review_completed_at = ""
    finalized         = $false
    refinement_ready  = $false
    refinement_review_completed = $false
    refinement_review_completed_at = ""
    refined_finalized = $false
}

$metadata | ConvertTo-Json -Depth 5 | Set-Content -Path $layout.Metadata -Encoding UTF8

Write-Output ("Initialized article workspace: {0}" -f $articleDir)
