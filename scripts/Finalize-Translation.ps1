param(
    [Parameter(Mandatory = $true)]
    [string]$ArticleDir,

    [string]$InputFile = "edit.wiki",

    [string]$OutputFile = "translation.wiki"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "ArticleLayout.ps1")
. (Join-Path $PSScriptRoot "SectionHeadings.ps1")
. (Join-Path $PSScriptRoot "SortKey.ps1")
. (Join-Path $PSScriptRoot "PublishSummary.ps1")

$layout = Ensure-ArticleLayout -ArticleDir $ArticleDir
$resolvedArticleDir = $layout.Root
$inputPath = Resolve-ArticleFilePath -Layout $layout -PathOrName $InputFile
$outputPath = Resolve-ArticleFilePath -Layout $layout -PathOrName $OutputFile
$publishSummaryPath = $layout.Translation.PublishSummary
$metadataPath = $layout.Metadata
$inventoryPath = $layout.Glossary.Inventory
$getWikiScript = Join-Path $PSScriptRoot "Get-WikipediaPage.ps1"

if (-not (Test-Path $inputPath)) {
    throw "Input file not found: $inputPath"
}

if (Test-Path $metadataPath) {
    $metadata = Get-Content -Path $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($null -eq $metadata.PSObject.Properties["translation_review_completed"] -or -not $metadata.translation_review_completed) {
        throw "Human translation approval has not been recorded. Run Approve-TranslationReview.ps1 after review."
    }
}

function Join-Segments {
    param(
        [string]$Left,
        [string]$Right
    )

    if ([string]::IsNullOrEmpty($Left)) {
        return $Right
    }

    $leftChar = $Left[$Left.Length - 1]
    $rightChar = $Right[0]

    if ($leftChar -match '[A-Za-z0-9]' -and $rightChar -match '[A-Za-z0-9]') {
        return ($Left + " " + $Right)
    }

    if ($leftChar -match '[\.\,\;\:\)]' -and $rightChar -match '[A-Za-z0-9]') {
        return ($Left + " " + $Right)
    }

    if ($leftChar -notmatch '[\p{IsHiragana}\p{IsKatakana}\p{IsCJKUnifiedIdeographs}]' -and $rightChar -match '[A-Za-z0-9]') {
        return ($Left + " " + $Right)
    }

    return ($Left + $Right)
}

function Get-JaCategoryName {
    param(
        [Parameter(Mandatory = $true)]
        [string]$EnglishCategoryName
    )

    $categoryTitle = "Category:$EnglishCategoryName"
    try {
        $langlink = & $getWikiScript -Title $categoryTitle -Lang "en" -Mode "langlinks" -TargetLang "ja" 2>$null
        if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($langlink) -or $langlink -eq "NO_LANGLINK") {
            return ""
        }

        $jaCategory = $langlink.Trim()
        $jaCategory = $jaCategory -replace '^(Category|カテゴリ):', ''
        return $jaCategory.Trim()
    }
    catch {
        return ""
    }
}

$lines = Get-Content -Path $inputPath -Encoding UTF8
$builder = [System.Text.StringBuilder]::new()
$pending = ""

foreach ($line in $lines) {
    if ($line -match '^\[\+(\d{3})\+\]$') {
        if ($pending.Length -gt 0) {
            [void]$builder.AppendLine($pending.TrimEnd())
            $pending = ""
        }
        [void]$builder.AppendLine("")
        continue
    }

    if ($line -match '^\[-(\d{3})-\](.*)$') {
        $payload = $Matches[2]

        if ($payload -match '^(=+|\||\*|#|:|;|\{\{|\}\}|\[\[File:|\[\[Image:|\[\[Category:|<!--|</?ref)') {
            if ($pending.Length -gt 0) {
                [void]$builder.AppendLine($pending.TrimEnd())
                $pending = ""
            }
            [void]$builder.AppendLine($payload)
        }
        else {
            $pending = Join-Segments -Left $pending -Right $payload.Trim()
        }
        continue
    }

    if ($pending.Length -gt 0) {
        [void]$builder.AppendLine($pending.TrimEnd())
        $pending = ""
    }
    [void]$builder.AppendLine($line)
}

if ($pending.Length -gt 0) {
    [void]$builder.AppendLine($pending.TrimEnd())
}

$result = $builder.ToString()
$result = [regex]::Replace($result, '<ref\b([^>]*)>(.*?)</ref>', {
    param($match)
    $attrs = $match.Groups[1].Value
    $inner = $match.Groups[2].Value
    $normalized = [regex]::Replace($inner, '\s*\r?\n\s*', ' ')
    return ("<ref{0}>{1}</ref>" -f $attrs, $normalized.Trim())
}, 'IgnoreCase,Singleline')
$result = Convert-StandardSectionHeadingsToJapanese -Text $result
$result = [regex]::Replace($result, '([。、「」』】）])\s+([0-9一-龯ぁ-んァ-ン\{\[<])', '$1$2')
$result = [regex]::Replace($result, '(^==+.*?==+\r?\n)(?!\r?\n)', "`$1`r`n", 'Multiline')
$result = [regex]::Replace($result, '(\r?\n){3,}', "`r`n`r`n")

$categoryCache = @{}
$localizedLines = New-Object System.Collections.Generic.List[string]
foreach ($line in ($result -split "\r?\n")) {
    if ($line -match '^\[\[Category:(.+?)\]\]$') {
        $body = $Matches[1]
        $categoryName = $body
        $sortKey = ""
        if ($body -match '^(.+?)\|(.+)$') {
            $categoryName = $Matches[1]
            $sortKey = $Matches[2]
        }

        if (-not $categoryCache.ContainsKey($categoryName)) {
            $categoryCache[$categoryName] = Get-JaCategoryName -EnglishCategoryName $categoryName
        }

        $jaCategoryName = $categoryCache[$categoryName]
        if (-not [string]::IsNullOrWhiteSpace($jaCategoryName)) {
            $line = if ([string]::IsNullOrWhiteSpace($sortKey)) {
                "[[Category:$jaCategoryName]]"
            }
            else {
                "[[Category:$jaCategoryName|$sortKey]]"
            }
        }
    }

    $localizedLines.Add($line)
}
$result = [string]::Join("`r`n", $localizedLines)

if (Test-Path $metadataPath) {
    $metadata = Get-Content -Path $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json
    $primaryTitle = Get-PrimaryJaTitle -Metadata $metadata -InventoryPath $inventoryPath -FallbackText $result
    $sortKey = Get-JapaneseDefaultSort -JaTitle $primaryTitle -PersonStyle:(Test-PersonArticle -Text $result)
    if (-not [string]::IsNullOrWhiteSpace($sortKey)) {
        $result = Set-DefaultSortLine -Text $result -SortKey $sortKey
    }
}

if ($result -match '\[\+(\d{3})\+\]|\[-(\d{3})-\]') {
    throw "Marker removal failed; markers remain in finalized output."
}

Set-Content -Path $outputPath -Value $result -Encoding UTF8

if (Test-Path $metadataPath) {
    $metadata = Get-Content -Path $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json
    $publishSummary = Get-PublishSummaryText -Metadata $metadata
    if (-not [string]::IsNullOrWhiteSpace($publishSummary)) {
        Set-Content -Path $publishSummaryPath -Value $publishSummary -Encoding UTF8
    }
    $metadata.finalized = $true
    $metadata.status = "finalized"
    $metadata | ConvertTo-Json -Depth 5 | Set-Content -Path $metadataPath -Encoding UTF8
}

Write-Output ("Finalized translation: {0}" -f $outputPath)
