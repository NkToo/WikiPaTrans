Set-StrictMode -Version Latest

function Convert-StandardSectionHeadingsToJapanese {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Text
    )

    $headingMap = [ordered]@{
        "References"     = "参考文献"
        "Notes"          = "注釈"
        "Bibliography"   = "文献"
        "See also"       = "関連項目"
        "External links" = "外部リンク"
        "Further reading" = "参考文献"
    }

    $result = $Text
    foreach ($entry in $headingMap.GetEnumerator()) {
        $pattern = "(?m)^(={2,6})\s*" + [regex]::Escape($entry.Key) + "\s*(\1)\s*$"
        $replacement = '$1' + $entry.Value + '$2'
        $result = [regex]::Replace($result, $pattern, $replacement)
    }

    $result = [regex]::Replace($result, '(?m)^(={2,6})\s*(.*?)\s*(\1)\s*$', '$1 $2 $3')

    return $result
}

function Find-EnglishStandardSectionHeadings {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Text
    )

    $foundHeadings = New-Object System.Collections.Generic.List[string]
    foreach ($heading in @("References", "Notes", "Bibliography", "See also", "External links", "Further reading")) {
        if ($Text -match ("(?m)^={2,6}\s*" + [regex]::Escape($heading) + "\s*={2,6}\s*$")) {
            $foundHeadings.Add($heading)
        }
    }

    return @($foundHeadings | Select-Object -Unique)
}
