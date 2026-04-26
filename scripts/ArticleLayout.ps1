function Get-ArticleLayout {
    param(
        [Parameter(Mandatory = $true)]
        [string]$ArticleDir
    )

    $root = [System.IO.Path]::GetFullPath($ArticleDir)
    $sourceDir = Join-Path $root "source"
    $glossaryDir = Join-Path $root "glossary"
    $translationDir = Join-Path $root "translation"
    $refinementDir = Join-Path $root "refinement"

    return [pscustomobject]@{
        Root       = $root
        Metadata   = Join-Path $root "metadata.json"
        SourceDir  = $sourceDir
        GlossaryDir = $glossaryDir
        TranslationDir = $translationDir
        RefinementDir = $refinementDir
        Source     = [pscustomobject]@{
            Original = Join-Path $sourceDir "original.wiki"
            Lined    = Join-Path $sourceDir "original_lined.wiki"
        }
        Glossary   = [pscustomobject]@{
            Inventory = Join-Path $glossaryDir "glossary_inventory.csv"
            Glossary  = Join-Path $glossaryDir "glossary.md"
            Review    = Join-Path $glossaryDir "glossary_review.md"
        }
        Translation = [pscustomobject]@{
            Draft     = Join-Path $translationDir "draft.wiki"
            Edit      = Join-Path $translationDir "edit.wiki"
            Alerts    = Join-Path $translationDir "draft_alerts.md"
            Final     = Join-Path $translationDir "translation.wiki"
            Checklist = Join-Path $translationDir "qa_checklist.md"
            PublishSummary = Join-Path $translationDir "publish_summary.txt"
        }
        Refinement = [pscustomobject]@{
            Review = Join-Path $refinementDir "refinement_review.md"
            Edit   = Join-Path $refinementDir "refined_edit.wiki"
            Final  = Join-Path $refinementDir "refined_translation.wiki"
        }
    }
}

function Resolve-ArticleFilePath {
    param(
        [Parameter(Mandatory = $true)]
        $Layout,

        [Parameter(Mandatory = $true)]
        [string]$PathOrName
    )

    $map = @{
        "metadata.json"         = $Layout.Metadata
        "original.wiki"         = $Layout.Source.Original
        "original_lined.wiki"   = $Layout.Source.Lined
        "glossary_inventory.csv" = $Layout.Glossary.Inventory
        "glossary.md"           = $Layout.Glossary.Glossary
        "glossary_review.md"    = $Layout.Glossary.Review
        "draft.wiki"            = $Layout.Translation.Draft
        "edit.wiki"             = $Layout.Translation.Edit
        "draft_alerts.md"       = $Layout.Translation.Alerts
        "translation.wiki"      = $Layout.Translation.Final
        "qa_checklist.md"       = $Layout.Translation.Checklist
        "publish_summary.txt"   = $Layout.Translation.PublishSummary
        "refinement_review.md"  = $Layout.Refinement.Review
        "refined_edit.wiki"     = $Layout.Refinement.Edit
        "refined_translation.wiki" = $Layout.Refinement.Final
    }

    if ($map.ContainsKey($PathOrName)) {
        return $map[$PathOrName]
    }

    if ([System.IO.Path]::IsPathRooted($PathOrName)) {
        return $PathOrName
    }

    return Join-Path $Layout.Root $PathOrName
}

function Ensure-ArticleLayout {
    param(
        [Parameter(Mandatory = $true)]
        [string]$ArticleDir
    )

    $layout = Get-ArticleLayout -ArticleDir $ArticleDir
    New-Item -ItemType Directory -Path $layout.Root -Force | Out-Null

    foreach ($dir in @($layout.SourceDir, $layout.GlossaryDir, $layout.TranslationDir, $layout.RefinementDir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }

    $legacyMap = @{
        "original.wiki"         = $layout.Source.Original
        "original_lined.wiki"   = $layout.Source.Lined
        "glossary_inventory.csv" = $layout.Glossary.Inventory
        "glossary.md"           = $layout.Glossary.Glossary
        "glossary_review.md"    = $layout.Glossary.Review
        "draft.wiki"            = $layout.Translation.Draft
        "edit.wiki"             = $layout.Translation.Edit
        "draft_alerts.md"       = $layout.Translation.Alerts
        "translation.wiki"      = $layout.Translation.Final
        "qa_checklist.md"       = $layout.Translation.Checklist
        "publish_summary.txt"   = $layout.Translation.PublishSummary
        "refinement_review.md"  = $layout.Refinement.Review
        "refined_edit.wiki"     = $layout.Refinement.Edit
        "refined_translation.wiki" = $layout.Refinement.Final
    }

    foreach ($entry in $legacyMap.GetEnumerator()) {
        $legacyPath = Join-Path $layout.Root $entry.Key
        $targetPath = $entry.Value

        if (-not (Test-Path $legacyPath)) {
            continue
        }

        if (Test-Path $targetPath) {
            throw "Both legacy and staged copies exist for $($entry.Key). Resolve manually: $legacyPath / $targetPath"
        }

        Move-Item -LiteralPath $legacyPath -Destination $targetPath
    }

    return $layout
}
