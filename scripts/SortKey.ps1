Set-StrictMode -Version Latest

function Convert-KatakanaToHiragana {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Text
    )

    $builder = [System.Text.StringBuilder]::new()
    foreach ($char in $Text.ToCharArray()) {
        $code = [int][char]$char
        if ($code -ge 0x30A1 -and $code -le 0x30F6) {
            [void]$builder.Append([char]($code - 0x60))
        }
        else {
            [void]$builder.Append($char)
        }
    }

    return $builder.ToString()
}

function Get-UnderlyingVowel {
    param(
        [Parameter(Mandatory = $true)]
        [char]$Kana
    )

    $char = [string]$Kana
    $groups = @{
        "あ" = "あかがさざただなはばぱまやらわぁゃゎ"
        "い" = "いきぎしじちぢにひびぴみりぃゐ"
        "う" = "うくぐすずつづぬふぶぷむゆるぅゅゔ"
        "え" = "えけげせぜてでねへべぺめれぇ"
        "お" = "おこごそぞとのほぼぽもよろをぉょ"
    }

    foreach ($vowel in $groups.Keys) {
        if ($groups[$vowel].Contains($char)) {
            return $vowel
        }
    }

    return ""
}

function Normalize-JapaneseSortText {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Text
    )

    $hiragana = Convert-KatakanaToHiragana -Text $Text
    $builder = [System.Text.StringBuilder]::new()

    for ($i = 0; $i -lt $hiragana.Length; $i++) {
        $char = $hiragana[$i]
        if ($char -eq [char]'ー') {
            $replacement = ""
            for ($j = $builder.Length - 1; $j -ge 0; $j--) {
                $replacement = Get-UnderlyingVowel -Kana $builder[$j]
                if ($replacement) {
                    break
                }
            }

            if ($replacement) {
                [void]$builder.Append($replacement)
            }
            continue
        }

        if ($char -eq [char]'・') {
            [void]$builder.Append(' ')
            continue
        }

        [void]$builder.Append($char)
    }

    $normalized = $builder.ToString()
    $normalized = $normalized -replace '\s+', ' '
    return $normalized.Trim()
}

function Test-PersonArticle {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Text
    )

    return (
        $Text -match '\{\{Infobox\s+(military person|person|scientist|artist|officeholder|biography)' -or
        $Text -match '\[\[Category:\d{3,4}年生' -or
        $Text -match '\[\[Category:\d{3,4}年没'
    )
}

function Get-PrimaryJaTitle {
    param(
        [Parameter(Mandatory = $true)]
        [object]$Metadata,
        [Parameter(Mandatory = $true)]
        [string]$InventoryPath,
        [Parameter(Mandatory = $true)]
        [string]$FallbackText
    )

    if (Test-Path $InventoryPath) {
        $rows = Import-Csv -Path $InventoryPath -Encoding UTF8
        $titleRow = $rows | Where-Object { $_.Source -eq $Metadata.title } | Select-Object -First 1
        if ($titleRow -and -not [string]::IsNullOrWhiteSpace($titleRow.JaTitle)) {
            return $titleRow.JaTitle.Trim()
        }
    }

    function Convert-WikiInlineToPlain {
        param([string]$Value)

        $plain = $Value
        $plain = [regex]::Replace($plain, '\[\[([^|\]]+)\|([^\]]+)\]\]', '$2')
        $plain = [regex]::Replace($plain, '\[\[([^\]]+)\]\]', '$1')
        $plain = [regex]::Replace($plain, '\{\{[^}]+\}\}', '')
        $plain = $plain -replace "'''+", ''
        return $plain.Trim()
    }

    if ($FallbackText -match '(?m)^\|\s*name\s*=\s*(.+)$') {
        $nameValue = Convert-WikiInlineToPlain -Value $Matches[1]
        if (-not [string]::IsNullOrWhiteSpace($nameValue)) {
            return $nameValue
        }
    }

    if ($FallbackText -match "(?m)^'''([^'\r\n]+)'''") {
        $leadValue = Convert-WikiInlineToPlain -Value $Matches[1]
        if (-not [string]::IsNullOrWhiteSpace($leadValue)) {
            return $leadValue
        }
    }

    return ""
}

function Get-JapaneseDefaultSort {
    param(
        [Parameter(Mandatory = $true)]
        [string]$JaTitle,
        [switch]$PersonStyle
    )

    if ([string]::IsNullOrWhiteSpace($JaTitle)) {
        return ""
    }

    $title = $JaTitle.Trim()
    if ($PersonStyle) {
        $parts = @($title -split '[・\s]+' | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
        if ($parts.Count -ge 2) {
            $family = $parts[-1]
            $rest = ($parts[0..($parts.Count - 2)] -join ' ')
            $title = "$family $rest"
        }
    }

    return Normalize-JapaneseSortText -Text $title
}

function Set-DefaultSortLine {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Text,
        [Parameter(Mandatory = $true)]
        [string]$SortKey
    )

    if ([string]::IsNullOrWhiteSpace($SortKey)) {
        return $Text
    }

    $defaultSortLine = "{{DEFAULTSORT:$SortKey}}"
    $lines = New-Object System.Collections.Generic.List[string]
    foreach ($line in ($Text -split "\r?\n")) {
        if ($line -match '^\{\{DEFAULTSORT:.*\}\}\s*$') {
            continue
        }
        $lines.Add($line)
    }

    $insertIndex = -1
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match '^\[\[Category:') {
            $insertIndex = $i
            break
        }
    }

    if ($insertIndex -ge 0) {
        $lines.Insert($insertIndex, $defaultSortLine)
        return [string]::Join("`r`n", $lines)
    }

    if ($lines.Count -gt 0 -and -not [string]::IsNullOrWhiteSpace($lines[$lines.Count - 1])) {
        $lines.Add("")
    }
    $lines.Add($defaultSortLine)
    return [string]::Join("`r`n", $lines)
}
