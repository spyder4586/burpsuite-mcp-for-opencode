<#
.SYNOPSIS
    Verifies that the Burp MCP server is reachable and speaking MCP (Streamable HTTP).

.DESCRIPTION
    Starts a raw MCP session against http://127.0.0.1:9876/mcp:
      1. POST initialize   -> reads mcp-session-id response header
      2. POST notifications/initialized
      3. POST tools/list   -> prints the names of the exposed tools
      4. POST tools/call base64_encode (non-approval utility tool) -> sanity check
    If Burp is not running, or the MCP tab toggle is OFF, step 1 fails.

    Works on Windows PowerShell 5.1+ / PowerShell 7+ (uses curl.exe, ships with Windows 10+).

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\test-mcp.ps1
#>
param(
    [string]$Url = "http://127.0.0.1:9876/mcp"
)
$ErrorActionPreference = "Stop"
$tmp = Join-Path $env:TEMP ("burp-mcp-test-" + [guid]::NewGuid().ToString("N").Substring(0, 8))
New-Item -ItemType Directory -Force -Path $tmp | Out-Null

function Post($bodyFile, $sid) {
    $args2 = @("-s", "--max-time", "20", "-X", "POST", $Url,
               "-H", "Content-Type: application/json",
               "-H", "Accept: application/json, text/event-stream")
    if ($sid) { $args2 += @("-H", "mcp-session-id: $sid") }
    $args2 += @("--data-binary", "@$bodyFile")
    return (& curl.exe @args2 2>$null) -join "`n"
}

try {
    # 1. initialize
    $init = '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"mcp-test","version":"1.0"}}}'
    $initFile = Join-Path $tmp "init.req"; $hdrFile = Join-Path $tmp "init.hdr"; $bodyFile = Join-Path $tmp "init.body"
    [IO.File]::WriteAllText($initFile, $init)
    & curl.exe -s --max-time 20 -D $hdrFile -o $bodyFile -X POST $Url -H "Content-Type: application/json" -H "Accept: application/json, text/event-stream" --data-binary "@$initFile" 2>$null | Out-Null
    $hdr = [IO.File]::ReadAllText($hdrFile)
    if ($hdr -notmatch '(?im)^mcp-session-id:\s*(\S+)') {
        Write-Host "FAIL: no mcp-session-id returned. Is Burp running and the MCP tab toggle ON?" -ForegroundColor Red
        Write-Host $hdr
        exit 1
    }
    $sid = $matches[1].Trim()
    Write-Host "[OK] initialize -> session $sid" -ForegroundColor Green

    # 2. notifications/initialized
    $notif = Join-Path $tmp "notif.req"
    [IO.File]::WriteAllText($notif, '{"jsonrpc":"2.0","method":"notifications/initialized"}')
    Post $notif $sid | Out-Null
    Write-Host "[OK] notifications/initialized" -ForegroundColor Green

    # 3. tools/list
    $list = Join-Path $tmp "list.req"
    [IO.File]::WriteAllText($list, '{"jsonrpc":"2.0","id":2,"method":"tools/list","params":{}}')
    $resp = Post $list $sid
    $names = @()
    foreach ($m in [regex]::Matches($resp, '"name"\s*:\s*"([a-z0-9_]+)"')) {
        $n = $m.Groups[1].Value
        if ($n -notmatch '^(name|description|title)$') { $names += $n }
    }
    $names = $names | Select-Object -Unique
    Write-Host "[OK] tools/list -> $($names.Count) tools" -ForegroundColor Green
    $names | Sort-Object | ForEach-Object { Write-Host "       - $_" }

    # 4. tools/call base64_encode
    $call = Join-Path $tmp "call.req"
    [IO.File]::WriteAllText($call, '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"base64_encode","arguments":{"content":"hello burp mcp"}}}')
    $r = Post $call $sid
    if ($r -match 'aGVsbG8gYnVycCBtY3A=') { Write-Host "[OK] tools/call base64_encode -> aGVsbG8gYnVycCBtY3A=" -ForegroundColor Green }
    else { Write-Host "[!!] tools/call base64_encode unexpected response:" -ForegroundColor Yellow; Write-Host $r }
    Write-Host ""
    Write-Host "MCP server is working. Note: some tools (history, HTTP requests, Organizer, ...)" -ForegroundColor Cyan
    Write-Host "show an approval dialog inside Burp the first time they are called." -ForegroundColor Cyan
}
finally {
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
