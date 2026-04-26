param(
    [Parameter(Mandatory = $true)]
    [string]$Title,

    [ValidateSet("en", "ja")]
    [string]$Lang = "en",

    [ValidateSet("content", "exists", "langlinks", "summary", "metadata")]
    [string]$Mode = "content",

    [string]$TargetLang = "ja"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$userAgent = "WikiPaTrans/1.0"

function Invoke-UrlRequest {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Url
    )

    $pythonCommand = Get-Command python -ErrorAction SilentlyContinue
    if ($pythonCommand) {
        $script = @'
import sys
import urllib.request

url = sys.argv[1]
user_agent = sys.argv[2]
req = urllib.request.Request(url, headers={"User-Agent": user_agent})
with urllib.request.urlopen(req, timeout=30) as resp:
    sys.stdout.buffer.write(resp.read())
'@

        $body = $script | & $pythonCommand.Source - $Url $userAgent
        if ($LASTEXITCODE -ne 0) {
            throw "Python HTTP fetch failed for URL: $Url"
        }
        return $body
    }

    $response = Invoke-WebRequest -Uri $Url -UserAgent $userAgent -TimeoutSec 30
    return $response.Content
}

function Invoke-WikiApi {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Url
    )

    $content = Invoke-UrlRequest -Url $Url
    $convertFromJson = Get-Command ConvertFrom-Json
    $hasDepth = $null -ne $convertFromJson.Parameters["Depth"]

    if ($hasDepth) {
        return $content | ConvertFrom-Json -Depth 20
    }

    return $content | ConvertFrom-Json
}

function Get-FirstPage {
    param([Parameter(Mandatory = $true)]$QueryResult)

    return ($QueryResult.query.pages.PSObject.Properties | Select-Object -First 1).Value
}

function Test-PageMissing {
    param([Parameter(Mandatory = $true)]$Page)

    return $null -ne $Page.PSObject.Properties["missing"]
}

$encodedTitle = [uri]::EscapeDataString($Title)

switch ($Mode) {
    "content" {
        $url = "https://$Lang.wikipedia.org/w/api.php?action=query&titles=$encodedTitle&prop=revisions&rvprop=ids|timestamp|content&rvslots=main&redirects=1&format=json"
        $json = Invoke-WikiApi -Url $url
        $page = Get-FirstPage -QueryResult $json

        if (Test-PageMissing -Page $page) {
            Write-Error "Page not found: $Title"
        }

        $page.revisions[0].slots.main.'*'
        return
    }

    "exists" {
        $url = "https://$Lang.wikipedia.org/w/api.php?action=query&titles=$encodedTitle&redirects=1&format=json"
        $json = Invoke-WikiApi -Url $url
        $pageProp = $json.query.pages.PSObject.Properties | Select-Object -First 1

        if ($pageProp.Name -match "^-") {
            Write-Output "NOT_FOUND"
            exit 1
        }

        Write-Output ("EXISTS:{0}" -f $pageProp.Value.title)
        return
    }

    "langlinks" {
        $url = "https://$Lang.wikipedia.org/w/api.php?action=query&titles=$encodedTitle&prop=langlinks&lllang=$TargetLang&lllimit=max&redirects=1&format=json"
        $json = Invoke-WikiApi -Url $url
        $page = Get-FirstPage -QueryResult $json

        $langlinksProperty = $page.PSObject.Properties["langlinks"]
        if ($langlinksProperty) {
            foreach ($link in @($langlinksProperty.Value)) {
                if ($link.lang -eq $TargetLang) {
                    Write-Output $link.'*'
                    return
                }
            }
        }

        Write-Output "NO_LANGLINK"
        exit 1
    }

    "summary" {
        $url = "https://$Lang.wikipedia.org/api/rest_v1/page/summary/$encodedTitle"
        $json = Invoke-WikiApi -Url $url
        Write-Output $json.extract
        return
    }

    "metadata" {
        $url = "https://$Lang.wikipedia.org/w/api.php?action=query&titles=$encodedTitle&prop=info|revisions&rvprop=ids|timestamp&rvlimit=1&redirects=1&inprop=url&format=json"
        $json = Invoke-WikiApi -Url $url
        $page = Get-FirstPage -QueryResult $json

        if (Test-PageMissing -Page $page) {
            Write-Error "Page not found: $Title"
        }

        [pscustomobject]@{
            Title      = $page.title
            FullUrl    = $page.fullurl
            RevisionId = $page.revisions[0].revid
            Timestamp  = $page.revisions[0].timestamp
        } | ConvertTo-Json -Depth 5
        return
    }
}

