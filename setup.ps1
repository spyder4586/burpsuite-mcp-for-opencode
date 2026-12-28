<#
.SYNOPSIS
    Installs the Burp Suite MCP Server extension into Burp Suite and connects it to OpenCode.

.DESCRIPTION
    Copies burp-mcp-server-1.4.1.bapp (official PortSwigger "MCP Server" BApp, v1.4.1)
    to %USERPROFILE%\burp-extensions and registers the MCP server in OpenCode's global
    config (mcp.servers.burp -> http://127.0.0.1:9876/mcp).

    Safe to run more than once:
      * the .bapp is copied again (idempotent)
      * OpenCode config is backed up and only the "mcp.servers.burp" entry is added/updated;
        all other settings (providers, API keys, ...) are preserved.
    Burp Suite is NOT modified by this script - the extension is loaded once from Burp's UI
    (see README.md, step 3).

.PARAMETER BurpExtensionsDir
    Where the .bapp is copied. Default: %USERPROFILE%\burp-extensions

.PARAMETER SkipOpenCode
    Only copy the extension, do not touch OpenCode config.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\setup.ps1
#>
param(
    [string]$BurpExtensionsDir = (Join-Path $env:USERPROFILE "burp-extensions"),
    [switch]$SkipOpenCode
)
$ErrorActionPreference = "Stop"

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$bappName = "burp-mcp-server-1.4.1.bapp"
$bappSrc = Join-Path $here $bappName
$mcpUrl = "http://127.0.0.1:9876/mcp"

function Write-Step($msg) { Write-Host "==> $msg" -ForegroundColor Cyan }
function Write-Ok($msg)   { Write-Host "    [OK] $msg" -ForegroundColor Green }
function Write-Warn2($msg){ Write-Host "    [!!] $msg" -ForegroundColor Yellow }

# ---------------------------------------------------------------- 1. BApp file
Write-Step "Copying Burp MCP Server extension"
if (-not (Test-Path $bappSrc)) { throw "Missing $bappSrc - keep this folder intact." }

$shaFile = "$bappSrc.sha256"
if (Test-Path $shaFile) {
    $expected = ((Get-Content $shaFile -Raw) -split '\s+')[0].ToLower()
    $actual = (Get-FileHash $bappSrc -Algorithm SHA256).Hash.ToLower()
    if ($expected -ne $actual) { Write-Warn2 "SHA256 of $bappName does not match the .sha256 file (continuing)." }
    else { Write-Ok "SHA256 verified: $actual" }
}

New-Item -ItemType Directory -Force -Path $BurpExtensionsDir | Out-Null
$bappDst = Join-Path $BurpExtensionsDir $bappName
Copy-Item $bappSrc $bappDst -Force
Write-Ok "Copied to $bappDst"

# ---------------------------------------------------------------- 2. OpenCode config
if (-not $SkipOpenCode) {
    Write-Step "Configuring OpenCode MCP client"
    $configDir = Join-Path $env:USERPROFILE ".config\opencode"
    New-Item -ItemType Directory -Force -Path $configDir | Out-Null
    $configPath = Join-Path $configDir "opencode.jsonc"

    $cfg = [ordered]@{}
    if (Test-Path $configPath) {
        $raw = [IO.File]::ReadAllText($configPath)
        # strip // line comments (not inside strings) and trailing commas so ConvertFrom-Json accepts JSONC
        $noComments = [regex]::Replace($raw, '(?m)^\s*//.*$', '')
        $noComments = [regex]::Replace($noComments, '(?<=[}\]"0-9eE])\s*//[^\r\n"]*$', '')
        $noComments = [regex]::Replace($noComments, ',(\s*[}\]])', '$1')
        try {
            $parsed = $noComments | ConvertFrom-Json
            foreach ($p in $parsed.PSObject.Properties) { $cfg[$p.Name] = $p.Value }
        } catch {
            Write-Warn2 "Could not parse existing $configPath ($($_.Exception.Message)). A fresh config will be written (old file backed up)."
        }
        $backup = "$configPath.pre-burp-mcp.$(Get-Date -Format 'yyyyMMdd-HHmmss').bak"
        Copy-Item $configPath $backup -Force
        Write-Ok "Backed up existing config to $backup"
    } else {
        Write-Ok "No existing OpenCode config found - creating $configPath"
    }

    # ensure mcp.servers.burp exists (preserve other MCP servers)
    if (-not $cfg.Contains("mcp") -or $null -eq $cfg["mcp"]) { $cfg["mcp"] = [ordered]@{} }
    $mcp = $cfg["mcp"]
    if ($mcp -is [pscustomobject]) {
        $m = [ordered]@{}; foreach ($p in $mcp.PSObject.Properties) { $m[$p.Name] = $p.Value }; $mcp = $m; $cfg["mcp"] = $mcp
    }
    if (-not $mcp.Contains("servers") -or $null -eq $mcp["servers"]) { $mcp["servers"] = [ordered]@{} }
    $servers = $mcp["servers"]
    if ($servers -is [pscustomobject]) {
        $s = [ordered]@{}; foreach ($p in $servers.PSObject.Properties) { $s[$p.Name] = $p.Value }; $servers = $s; $mcp["servers"] = $servers
    }
    $servers["burp"] = [ordered]@{ type = "remote"; url = $mcpUrl; oauth = $false }

    $json = $cfg | ConvertTo-Json -Depth 40
    [IO.File]::WriteAllText($configPath, $json, (New-Object System.Text.UTF8Encoding($false)))
    Write-Ok "Wrote $configPath (mcp.servers.burp -> $mcpUrl)"
}

# ---------------------------------------------------------------- 3. Summary
Write-Host ""
Write-Host "Done." -ForegroundColor Green
Write-Host "Next steps:"
Write-Host "  1. Start Burp Suite (Community or Professional)."
Write-Host "  2. Extensions -> Installed -> Add -> Java -> select:"
Write-Host "       $bappDst"
Write-Host "  3. Open the new 'MCP' tab and make sure the toggle is ON (default: http://127.0.0.1:9876)."
Write-Host "  4. In a new terminal run:  opencode mcp list   (expect: burp connected)"
Write-Host "  5. In OpenCode ask the agent to call a Burp MCP tool; approve the prompt shown in Burp."
