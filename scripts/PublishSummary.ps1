Set-StrictMode -Version Latest

function Get-JapaneseWeekday {
    param(
        [Parameter(Mandatory = $true)]
        [datetime]$UtcDate
    )

    switch ($UtcDate.DayOfWeek) {
        "Sunday" { return "日" }
        "Monday" { return "月" }
        "Tuesday" { return "火" }
        "Wednesday" { return "水" }
        "Thursday" { return "木" }
        "Friday" { return "金" }
        "Saturday" { return "土" }
    }
}

function Get-SourceRevisionUtc {
    param(
        [Parameter(Mandatory = $true)]
        [object]$Metadata
    )

    $timestampText = [string]$Metadata.fetched_at
    if ([string]::IsNullOrWhiteSpace($timestampText)) {
        return $null
    }

    $styles = [System.Globalization.DateTimeStyles]::AssumeUniversal -bor [System.Globalization.DateTimeStyles]::AdjustToUniversal
    $parsed = [datetime]::MinValue
    if ([datetime]::TryParse($timestampText, [System.Globalization.CultureInfo]::InvariantCulture, $styles, [ref]$parsed)) {
        return $parsed
    }

    if ([datetime]::TryParse($timestampText, [System.Globalization.CultureInfo]::GetCultureInfo("ja-JP"), $styles, [ref]$parsed)) {
        return $parsed
    }

    if ([datetime]::TryParse($timestampText, [System.Globalization.CultureInfo]::GetCultureInfo("en-US"), $styles, [ref]$parsed)) {
        return $parsed
    }

    return $null
}

function Get-PublishSummaryText {
    param(
        [Parameter(Mandatory = $true)]
        [object]$Metadata
    )

    $utcDate = Get-SourceRevisionUtc -Metadata $Metadata
    $title = [string]$Metadata.title
    if ([string]::IsNullOrWhiteSpace($title)) {
        return ""
    }

    if ($null -eq $utcDate) {
        return ("[[:en:{0}]] の翻訳により作成" -f $title)
    }

    $weekday = Get-JapaneseWeekday -UtcDate $utcDate
    $formatted = "{0}年{1}月{2}日 ({3}) {4:00}:{5:00} UTC" -f $utcDate.Year, $utcDate.Month, $utcDate.Day, $weekday, $utcDate.Hour, $utcDate.Minute
    return ("[[:en:{0}]] ({1})の翻訳により作成" -f $title, $formatted)
}
