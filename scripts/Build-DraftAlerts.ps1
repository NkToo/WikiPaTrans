param(
    [Parameter(Mandatory = $true)]
    [string]$ArticleDir,

    [string]$InputFile = "edit.wiki",

    [string]$OutputFile = "draft_alerts.md"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

. (Join-Path $PSScriptRoot "ArticleLayout.ps1")

$layout = Ensure-ArticleLayout -ArticleDir $ArticleDir
$inputPath = Resolve-ArticleFilePath -Layout $layout -PathOrName $InputFile
$outputPath = Resolve-ArticleFilePath -Layout $layout -PathOrName $OutputFile

if (-not (Test-Path $inputPath)) {
    throw "Input file not found: $inputPath"
}

$latinAlerts = New-Object System.Collections.Generic.List[object]
$referentAlerts = New-Object System.Collections.Generic.List[object]
$faithfulnessAlerts = New-Object System.Collections.Generic.List[object]
$targetByLine = @{}
$inRefBlock = $false

$lines = Get-Content -Path $inputPath -Encoding UTF8
$sourceLinesPath = $layout.Source.Lined
$sourceByLine = @{}

if (Test-Path $sourceLinesPath) {
    foreach ($sourceLine in (Get-Content -Path $sourceLinesPath -Encoding UTF8)) {
        if ($sourceLine -match '^\[[-+](\d{3})[-+]\](.*)$') {
            $sourceByLine[$Matches[1]] = $Matches[2]
        }
    }
}

foreach ($line in $lines) {
    if ($line -notmatch '^\[-(\d{3})-\](.*)$') {
        continue
    }

    $lineNo = $Matches[1]
    $payload = $Matches[2]
    $targetByLine[$lineNo] = $payload.Trim()

    if ($inRefBlock) {
        if ($payload -match '</ref>') {
            $inRefBlock = $false
        }
        continue
    }

    $openRefCount = ([regex]::Matches($payload, '<ref[^>]*>')).Count
    $closeRefCount = ([regex]::Matches($payload, '</ref>')).Count

    if ($openRefCount -gt $closeRefCount) {
        $payload = [regex]::Replace($payload, '<ref.*$', '', 'IgnoreCase')
        $inRefBlock = $true
    }

    if ($payload -match '^(=+|\||\*|#|:|;|\{\{|\}\}|\[\[Category:|<!--|</?ref)') {
        continue
    }

    $sample = $payload
    $sample = [regex]::Replace($sample, '<ref.*$', '', 'IgnoreCase')
    $sample = [regex]::Replace($sample, '\{\{[^{}]*\}\}', '')
    $sample = [regex]::Replace($sample, '\[\[[^\]]*\]\]', '')

    $latinPattern = "\b[A-Za-z][A-Za-z'’-]*(?:\s+[A-Za-z][A-Za-z'’-]*)*\b"
    $latinTerms = @([regex]::Matches($sample, $latinPattern) | ForEach-Object {
        $_.Value
    } | Where-Object {
        $_ -notmatch '^(ref|name|title|url|website|language|access|date)$'
    } | Select-Object -Unique)

    if ($latinTerms.Count -gt 0) {
        $latinAlerts.Add([pscustomobject]@{
            Line  = $lineNo
            Terms = ($latinTerms -join ", ")
            Text  = $payload.Trim()
        })
    }

    if ($payload -match '(?<![一-龯ぁ-んァ-ン])(王|将軍|提督|司令官)(が|は|を|に|と)') {
        $referentAlerts.Add([pscustomobject]@{
            Line = $lineNo
            Text = $payload.Trim()
        })
    }
}

foreach ($lineNo in ($sourceByLine.Keys | Sort-Object)) {
    if (-not $targetByLine.ContainsKey($lineNo)) {
        continue
    }

    $sourcePayload = $sourceByLine[$lineNo]
    $targetPayload = $targetByLine[$lineNo]
    $reasons = New-Object System.Collections.Generic.List[string]

    if ($sourcePayload -match '\bthe king\b|\bthe queen\b|\bthe general\b|\bthe commander\b|\bhis army\b|\bher army\b|\btheir army\b') {
        $reasons.Add("generic referent in source; avoid silently resolving it in translation")
    }

    if ($sourcePayload -match '\bfell at\b|\bfell in\b|\bpulled out after\b') {
        $reasons.Add("event wording is easy to over-interpret; keep translation source-faithful and move upgrades to refinement")
    }

    if ($targetPayload -match '^(しかし|だが|そのため|そこで|すると)') {
        $reasons.Add("translation begins with an explicit discourse marker; confirm the source really warrants that relation")
    }

    if ($reasons.Count -gt 0) {
        $faithfulnessAlerts.Add([pscustomobject]@{
            Line       = $lineNo
            Reasons    = ($reasons -join "; ")
            SourceText = $sourcePayload.Trim()
            TargetText = $targetPayload
        })
    }
}

$builder = [System.Text.StringBuilder]::new()
[void]$builder.AppendLine("# Draft Alerts")
[void]$builder.AppendLine("")
[void]$builder.AppendLine("ドラフト中の未訳語・要確認語・一般名詞参照の検出結果です。")
[void]$builder.AppendLine("")
[void]$builder.AppendLine("## Latin Terms In Prose")
[void]$builder.AppendLine("")

if ($latinAlerts.Count -eq 0) {
    [void]$builder.AppendLine("検出なし。")
}
else {
    foreach ($alert in $latinAlerts) {
        [void]$builder.AppendLine(('- line {0}: `{1}`' -f $alert.Line, $alert.Terms))
        [void]$builder.AppendLine(("  " + $alert.Text))
    }
}

[void]$builder.AppendLine("")
[void]$builder.AppendLine("## Generic Referents")
[void]$builder.AppendLine("")

if ($referentAlerts.Count -eq 0) {
    [void]$builder.AppendLine("検出なし。")
}
else {
    foreach ($alert in $referentAlerts) {
        [void]$builder.AppendLine(("- line {0}: {1}" -f $alert.Line, $alert.Text))
    }
}

[void]$builder.AppendLine("")
[void]$builder.AppendLine("## Source-Faithfulness Watchlist")
[void]$builder.AppendLine("")

if ($faithfulnessAlerts.Count -eq 0) {
    [void]$builder.AppendLine("検出なし。")
}
else {
    [void]$builder.AppendLine("以下は自動で気付きやすい高リスク箇所だけを出しています。完全な review の代わりではありません。")
    [void]$builder.AppendLine("")
    foreach ($alert in $faithfulnessAlerts) {
        [void]$builder.AppendLine(("- line {0}: {1}" -f $alert.Line, $alert.Reasons))
        [void]$builder.AppendLine(("  - source: " + $alert.SourceText))
        [void]$builder.AppendLine(("  - translation: " + $alert.TargetText))
    }
}

[void]$builder.AppendLine("")
[void]$builder.AppendLine("## Manual Notes")
[void]$builder.AppendLine("")
[void]$builder.AppendLine("- 必要ならここに人間またはエージェントが補足を書く。")
[void]$builder.AppendLine('  - source term: `原語`')
[void]$builder.AppendLine('  - confidence: `high` / `medium` / `low`')
[void]$builder.AppendLine("  - rationale: なぜ確認が必要か。")
[void]$builder.AppendLine('  - evidence: 訳語の根拠。未確認なら `未確認` と明記。')

Set-Content -Path $outputPath -Value $builder.ToString() -Encoding UTF8
Write-Output ("Built draft alerts: {0}" -f $outputPath)
