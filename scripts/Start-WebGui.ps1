param(
    [string]$BindHost = "127.0.0.1",
    [int]$Port = 8765,
    [switch]$OpenBrowser
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$projectRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot ".."))
$serverScript = Join-Path $projectRoot "gui\server.py"

if (-not (Test-Path $serverScript)) {
    throw "GUI server not found: $serverScript"
}

$url = "http://{0}:{1}" -f $BindHost, $Port

if ($OpenBrowser) {
    Start-Process $url | Out-Null
}

Write-Output ("Starting browser GUI on: {0}" -f $url)
python $serverScript --host $BindHost --port $Port
