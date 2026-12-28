#requires -Version 5.1
<#
.SYNOPSIS
  End-to-end test for Z.ImLang native MCP server + Z-AgentHub integration.

.DESCRIPTION
  Starts real processes:
    1. imlang-mcp.exe --http ...  (Streamable HTTP JSON-RPC 2.0 on /mcp)
    2. imlang-mcp.exe --stdio ... (newline-delimited JSON-RPC on stdin/stdout)
    3. Z-AgentHub hub_server.py configured with sources.mcp_servers=[{id:"imlang"}]

  Verifies:
    * /health, Bearer token rejection, initialize, notifications/initialized, tools/list (16 tools)
    * catalog tools: capabilities, list_styles, list_palettes, list_templates, list_examples,
      get_example (all 7), language_reference (cheatsheet + full)
    * render tools: imlang_render_card (png/webp/jpg), imlang_render_pack,
      imlang_fuse_images (grid + overlay), imlang_render (all 7 bundled examples,
      9-format exportall, Alpha PNG)
    * protocol errors: malformed JSON, unknown method, unknown tool, bad arguments
    * stdio transport end-to-end (pure JSON stdout, render_card writes a file)
    * Z-AgentHub exposes 11 mcp__imlang__* tools and proxies calls + file output

.PARAMETER Exe
  Path to imlang-mcp.exe. Default: <repo>\demos\lazarus\Binary\imlang-mcp.exe

.PARAMETER AgentHubDir
  Path to Z-AgentHub checkout. Default: Z_AGENTHUB_DIR or ..\Z-AgentHub next to the repo.

.PARAMETER PythonExe
  Python 3 executable. Default: python on PATH, then local Python installation.

.PARAMETER PortBase
  Base TCP port for MCP HTTP and AgentHub (default derives from PID).

.PARAMETER KeepWork
  Keep the temporary work directory and logs.
#>
param(
    [string]$Exe = '',
    [string]$AgentHubDir = '',
    [string]$PythonExe = '',
    [int]$PortBase = 0,
    [switch]$KeepWork
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RepoRoot = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
if ([string]::IsNullOrWhiteSpace($Exe)) {
    $Exe = Join-Path $RepoRoot 'demos\lazarus\Binary\imlang-mcp.exe'
}
if (-not (Test-Path -LiteralPath $Exe -PathType Leaf)) {
    throw ("missing {0}. Build first: lazbuild demos\lazarus\_344_ImLangMCP\_344_ImLangMCP.lpi" -f $Exe)
}
$Exe = [System.IO.Path]::GetFullPath($Exe)

function Resolve-Python {
    param([string]$Hint)
    $cands = New-Object System.Collections.Generic.List[string]
    if (-not [string]::IsNullOrWhiteSpace($Hint)) { $cands.Add($Hint) }
    if (-not [string]::IsNullOrWhiteSpace($env:Z_AGENTHUB_PYTHON)) { $cands.Add($env:Z_AGENTHUB_PYTHON) }
    $cmd = Get-Command python -ErrorAction SilentlyContinue
    if ($null -ne $cmd) { $cands.Add($cmd.Source) }
    $cmd3 = Get-Command python3 -ErrorAction SilentlyContinue
    if ($null -ne $cmd3) { $cands.Add($cmd3.Source) }
    if (-not [string]::IsNullOrWhiteSpace($env:SystemDrive)) {
        $cands.Add((Join-Path $env:SystemDrive 'Python314\python.exe'))
    }
    foreach ($c in $cands) {
        if (-not [string]::IsNullOrWhiteSpace($c) -and (Test-Path -LiteralPath $c -PathType Leaf)) { return $c }
    }
    throw 'python.exe not found. Pass -PythonExe <path-to-python.exe>.'
}

if ([string]::IsNullOrWhiteSpace($AgentHubDir)) {
    if (-not [string]::IsNullOrWhiteSpace($env:Z_AGENTHUB_DIR)) {
        $AgentHubDir = $env:Z_AGENTHUB_DIR
    }
    else {
        $guess = Join-Path (Split-Path -Parent $RepoRoot) 'Z-AgentHub'
        if (Test-Path -LiteralPath (Join-Path $guess 'src\hub_server.py') -PathType Leaf) { $AgentHubDir = $guess }
    }
}
if ([string]::IsNullOrWhiteSpace($AgentHubDir) -or -not (Test-Path -LiteralPath (Join-Path $AgentHubDir 'src\hub_server.py') -PathType Leaf)) {
    throw 'Z-AgentHub checkout not found. Pass -AgentHubDir <dir> or set Z_AGENTHUB_DIR.'
}
$AgentHubDir = [System.IO.Path]::GetFullPath($AgentHubDir)
$PythonExe = Resolve-Python $PythonExe

if ($PortBase -le 0) {
    $PortBase = 22000 + (($PID % 1000) * 2)
}
$McpPort = $PortBase
$HubPort = $PortBase + 1
$McpToken = 'imlang-mcp-test-' + ($PID % 10000)
$HubToken = 'imlang-hub-test-' + ($PID % 10000)

$WorkId = [Guid]::NewGuid().ToString('N').Substring(0, 8)
$Work = Join-Path ([System.IO.Path]::GetTempPath()) ('imlang-mcp-test-' + $WorkId)
$Ws = Join-Path $Work 'ws'
$HubWs = Join-Path $Work 'hub_ws'
New-Item -ItemType Directory -Force -Path $Work, $Ws, $HubWs | Out-Null

$script:Pass = 0
$script:Fail = 0
$script:FailLines = New-Object System.Collections.Generic.List[string]

function Check {
    param([string]$Name, [bool]$Cond, [string]$Detail = '')
    if ($Cond) {
        $script:Pass++
        Write-Host ('PASS  ' + $Name)
    }
    else {
        $script:Fail++
        $line = $Name + $(if ($Detail) { '  [' + $Detail + ']' } else { '' })
        $script:FailLines.Add($line)
        Write-Host ('FAIL  ' + $line)
    }
}

function Read-SharedText {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return '' }
    $share = [System.IO.FileShare]::ReadWrite -bor [System.IO.FileShare]::Delete
    $fs = New-Object System.IO.FileStream($Path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, $share)
    try {
        $sr = New-Object System.IO.StreamReader($fs, [System.Text.Encoding]::UTF8, $true)
        try { return $sr.ReadToEnd() } finally { $sr.Close() }
    }
    finally { $fs.Close() }
}

function Wait-FileMatch {
    param([string]$Path, [string]$Pattern, [int]$TimeoutSec = 20)
    $deadline = (Get-Date).AddSeconds($TimeoutSec)
    while ((Get-Date) -lt $deadline) {
        try {
            $txt = Read-SharedText $Path
            if ($txt -match $Pattern) { return $true }
        }
        catch { }
        Start-Sleep -Milliseconds 150
    }
    return $false
}

function Invoke-HttpJson {
    param(
        [string]$Method,
        [string]$Url,
        [string]$Token = '',
        [object]$Payload = $null,
        [string]$RawBody = '',
        [int]$TimeoutSec = 120
    )
    $req = [System.Net.HttpWebRequest]::Create($Url)
    $req.Method = $Method
    $req.Timeout = $TimeoutSec * 1000
    $req.ReadWriteTimeout = $TimeoutSec * 1000
    if (-not [string]::IsNullOrWhiteSpace($Token)) {
        $req.Headers.Add('Authorization', 'Bearer ' + $Token)
    }
    $bodyText = ''
    if ($null -ne $Payload) {
        $bodyText = ($Payload | ConvertTo-Json -Depth 30 -Compress)
    }
    elseif (-not [string]::IsNullOrWhiteSpace($RawBody)) {
        $bodyText = $RawBody
    }
    if ($Method -ne 'GET') {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($bodyText)
        $req.ContentType = 'application/json; charset=utf-8'
        $req.Accept = 'application/json, text/event-stream'
        $req.ContentLength = $bytes.Length
        $stream = $req.GetRequestStream()
        try { $stream.Write($bytes, 0, $bytes.Length) } finally { $stream.Close() }
    }
    $status = 0
    $respText = ''
    try {
        $resp = $req.GetResponse()
        try {
            $status = [int]$resp.StatusCode
            $reader = New-Object System.IO.StreamReader($resp.GetResponseStream(), [System.Text.Encoding]::UTF8)
            try { $respText = $reader.ReadToEnd() } finally { $reader.Close() }
        }
        finally { $resp.Close() }
    }
    catch [System.Net.WebException] {
        $webResp = $_.Exception.Response
        if ($null -eq $webResp) { throw }
        try {
            $status = [int]$webResp.StatusCode
            $reader = New-Object System.IO.StreamReader($webResp.GetResponseStream(), [System.Text.Encoding]::UTF8)
            try { $respText = $reader.ReadToEnd() } finally { $reader.Close() }
        }
        finally { $webResp.Close() }
    }
    $parsed = $null
    if (-not [string]::IsNullOrWhiteSpace($respText)) {
        try { $parsed = $respText | ConvertFrom-Json } catch { $parsed = $null }
    }
    return [pscustomobject]@{ Status = $status; Body = $respText; Json = $parsed }
}

function Mcp-Post {
    param([string]$Url, [string]$Token, [object]$Payload = $null, [string]$RawBody = '', [int]$TimeoutSec = 120)
    return Invoke-HttpJson -Method 'POST' -Url $Url -Token $Token -Payload $Payload -RawBody $RawBody -TimeoutSec $TimeoutSec
}

function Call-McpTool {
    param([string]$Url, [string]$Token, [string]$Name, [object]$Arguments, [int]$Id = 10, [int]$TimeoutSec = 120)
    $payload = @{
        jsonrpc = '2.0'
        id = $Id
        method = 'tools/call'
        params = @{ name = $Name; arguments = $Arguments }
    }
    return Mcp-Post -Url $Url -Token $Token -Payload $payload -TimeoutSec $TimeoutSec
}

function Get-DirectToolJson {
    param($Resp)
    $res = $Resp.Json.result
    if ($null -eq $res) { return $null }
    $txt = $res.content[0].text
    try { return ($txt | ConvertFrom-Json) } catch { return $null }
}

function Get-HubInnerJson {
    param($Resp)
    $res = $Resp.Json.result
    if ($null -eq $res) { return $null }
    $outerText = $res.content[0].text
    try {
        $outer = $outerText | ConvertFrom-Json
        if ($null -ne $outer.result) {
            if ($outer.result -is [string]) { return ($outer.result | ConvertFrom-Json) }
            return $outer.result
        }
        if ($null -ne $outer.ok) { return $outer }
    }
    catch { }
    return $null
}

function Get-MagicKind {
    param([string]$Path)
    $b = [System.IO.File]::ReadAllBytes($Path)
    if ($b.Length -lt 12) { return 'short' }
    if ($b[0] -eq 0x89 -and $b[1] -eq 0x50 -and $b[2] -eq 0x4E -and $b[3] -eq 0x47) { return 'png' }
    if ($b[0] -eq 0xFF -and $b[1] -eq 0xD8) { return 'jpg' }
    if ($b[0] -eq 0x52 -and $b[1] -eq 0x49 -and $b[2] -eq 0x46 -and $b[3] -eq 0x46 -and $b[8] -eq 0x57 -and $b[9] -eq 0x45 -and $b[10] -eq 0x42 -and $b[11] -eq 0x50) { return 'webp' }
    if ($b[0] -eq 0x47 -and $b[1] -eq 0x49 -and $b[2] -eq 0x46) { return 'gif' }
    if ($b[0] -eq 0x42 -and $b[1] -eq 0x4D) { return 'bmp' }
    return 'unknown'
}

function Test-PngHasAlpha {
    param([string]$Path)
    $b = [System.IO.File]::ReadAllBytes($Path)
    if ($b.Length -lt 26) { return $false }
    if (-not ($b[0] -eq 0x89 -and $b[1] -eq 0x50)) { return $false }
    $colorType = $b[25]
    return ($colorType -eq 4 -or $colorType -eq 6)
}

function Get-FilesIn {
    param([string]$Dir)
    if (-not (Test-Path -LiteralPath $Dir)) { return @() }
    return @(Get-ChildItem -LiteralPath $Dir -File -Recurse | Sort-Object FullName)
}

$mcpProc = $null
$hubProc = $null
$stdioProc = $null
$mcpOut = Join-Path $Work 'mcp.out'
$mcpErr = Join-Path $Work 'mcp.err'
$hubOut = Join-Path $Work 'hub.out'
$hubErr = Join-Path $Work 'hub.err'
$mcpUrl = 'http://127.0.0.1:' + $McpPort + '/mcp'
$healthUrl = 'http://127.0.0.1:' + $McpPort + '/health'
$hubBase = 'http://127.0.0.1:' + $HubPort
$hubMcp = $hubBase + '/mcp'

try {
    Write-Host ('work dir : ' + $Work)
    Write-Host ('exe      : ' + $Exe)
    Write-Host ('agenthub : ' + $AgentHubDir)

    $verOut = & $Exe --version 2>&1
    Check 'cli: --version reports imlang-mcp 1.13.0' ((($verOut -join ' ') -match 'Z\.ImLang MCP 1\.13\.0'))

    # 1) MCP HTTP server ---------------------------------------------------
    $mcpProc = Start-Process -FilePath $Exe -PassThru -WindowStyle Hidden `
        -ArgumentList @('--http', ('127.0.0.1:' + $McpPort), '--token', $McpToken, '--workspace', $Ws, '--run-ms', '240000') `
        -RedirectStandardOutput $mcpOut -RedirectStandardError $mcpErr
    Check 'mcp http: server ready' (Wait-FileMatch $mcpErr '\[ready\] Z\.ImLang MCP http=' 20) 'mcp.err'

    $r = Invoke-HttpJson -Method 'GET' -Url $healthUrl
    Check 'mcp http: GET /health ok (tools=16, auth=true)' ($r.Status -eq 200 -and $r.Json.ok -eq $true -and $r.Json.tools -eq 16 -and $r.Json.auth -eq $true -and $r.Json.version -eq '1.13.0') ('status=' + $r.Status)

    $initPayload = @{ jsonrpc = '2.0'; id = 1; method = 'initialize'; params = @{ protocolVersion = '2025-06-18'; capabilities = @{}; clientInfo = @{ name = 'imlang-test'; version = '1.0' } } }
    $r = Mcp-Post -Url $mcpUrl -Token '' -Payload $initPayload
    Check 'mcp auth: missing token -> 401' ($r.Status -eq 401) ('status=' + $r.Status)
    $r = Mcp-Post -Url $mcpUrl -Token 'wrong-token' -Payload $initPayload
    Check 'mcp auth: wrong token -> 401' ($r.Status -eq 401) ('status=' + $r.Status)

    $r = Mcp-Post -Url $mcpUrl -Token $McpToken -Payload $initPayload
    Check 'mcp initialize: protocol 2025-06-18 + serverInfo imlang-mcp 1.13.0' ($r.Status -eq 200 -and $r.Json.result.protocolVersion -eq '2025-06-18' -and $r.Json.result.serverInfo.name -eq 'imlang-mcp' -and $r.Json.result.serverInfo.version -eq '1.13.0' -and $null -ne $r.Json.result.capabilities.tools) ('status=' + $r.Status)

    $r = Mcp-Post -Url $mcpUrl -Token $McpToken -Payload @{ jsonrpc = '2.0'; method = 'notifications/initialized'; params = @{} }
    Check 'mcp notifications/initialized -> 202 empty' ($r.Status -eq 202 -and $r.Body -eq '') ('status=' + $r.Status)

    $r = Mcp-Post -Url $mcpUrl -Token $McpToken -Payload @{ jsonrpc = '2.0'; id = 2; method = 'tools/list' }
    $toolNames = @()
    if ($null -ne $r.Json.result) { $toolNames = @($r.Json.result.tools | ForEach-Object { $_.name }) }
    $expected = @('imlang_capabilities', 'imlang_render', 'imlang_render_card', 'imlang_render_pack', 'imlang_fuse_images', 'imlang_list_styles', 'imlang_list_palettes', 'imlang_list_templates', 'imlang_list_examples', 'imlang_get_example', 'imlang_language_reference', 'imlang_sd_status', 'imlang_sd_generate', 'imlang_ai_compose', 'imlang_auto_compose', 'imlang_list_industries')
    $missing = @($expected | Where-Object { $toolNames -notcontains $_ })
    Check 'mcp tools/list: 16 expected tools exposed' ($r.Status -eq 200 -and $toolNames.Count -eq 16 -and $missing.Count -eq 0) ('count=' + $toolNames.Count + ' missing=' + ($missing -join ','))

    $r = Mcp-Post -Url $mcpUrl -Token $McpToken -RawBody '{"jsonrpc": "2.0", "id": 3, "method": '
    Check 'mcp protocol: malformed JSON -> -32700' ($r.Status -eq 200 -and $r.Json.error.code -eq -32700) ('status=' + $r.Status + ' body=' + $r.Body.Substring(0, [Math]::Min(120, $r.Body.Length)))

    $r = Mcp-Post -Url $mcpUrl -Token $McpToken -Payload @{ jsonrpc = '2.0'; id = 4; method = 'no/such' }
    Check 'mcp protocol: unknown method -> -32601' ($r.Status -eq 200 -and $r.Json.error.code -eq -32601) ('status=' + $r.Status)

    $r = Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'no_such_tool' -Arguments @{} -Id 5
    Check 'mcp protocol: unknown tool -> isError true' ($r.Status -eq 200 -and $r.Json.result.isError -eq $true) ('status=' + $r.Status)

    # 2) Catalog tools -----------------------------------------------------
    $r = Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_capabilities' -Arguments @{} -Id 10
    $cap = Get-DirectToolJson $r
    $fmt = @($cap.formats)
    $expectFormats = @('png', 'png24', 'webp', 'webplossy', 'jpg', 'bmp', 'bmp24', 'gif', 'tga')
    $missFmt = @($expectFormats | Where-Object { $fmt -notcontains $_ })
    Check 'capabilities: ok, 9 formats, 109 styles, 136 palettes, 2225 templates, 16 tools' ($r.Status -eq 200 -and $cap.ok -eq $true -and $missFmt.Count -eq 0 -and @($cap.styles).Count -eq 109 -and @($cap.templates).Count -eq 2225 -and $cap.style_count -eq 109 -and $cap.template_count -eq 2225 -and @($cap.palettes).Count -eq 136 -and $cap.palette_count -eq 136 -and @($cap.scene_primitives).Count -ge 20 -and $cap.font_system -match 'candidate' -and $cap.version -eq '1.13.0' -and $cap.tool_count -eq 16) ('formats=' + ($fmt -join ','))

    $r = Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_auto_compose' -Arguments @{
        text = "Title: Quarterly KPI`n- Revenue: 1280`n- Active users: 42`n- Retention: 68%`n- Projects: 36"
        intent = 'kpi dashboard report 1080'
        output_file = 'auto_kpi.png'
        top = 3
    } -Id 20
    $ja = Get-DirectToolJson $r
    $autoScript = [string]$ja.script_file
    $autoImage = [string]$ja.image_file
    Check 'auto_compose: profiles inline text, ranks candidates and renders PNG' (
        $r.Status -eq 200 -and $ja.ok -eq $true -and $ja.rendered -eq $true -and
        @($ja.candidates).Count -ge 2 -and -not [string]::IsNullOrWhiteSpace($ja.selected.template) -and
        $ja.profile.metric_count -ge 3 -and
        (Test-Path -LiteralPath $autoScript) -and
        (Test-Path -LiteralPath $autoImage) -and
        (Get-Item -LiteralPath $autoImage).Length -gt 5000 -and
        (Get-MagicKind $autoImage) -eq 'png'
    ) ('template=' + $ja.selected.template + ' script=' + $autoScript + ' image=' + $autoImage)

    $r = Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_list_styles' -Arguments @{} -Id 11
    $j = Get-DirectToolJson $r
    Check 'list_styles: 109 styles incl hero/data-dashboard/skin-neon' ($r.Status -eq 200 -and $j.ok -eq $true -and $j.count -eq 109 -and (@($j.styles) -contains 'hero') -and (@($j.styles) -contains 'data-dashboard') -and (@($j.styles) -contains 'skin-neon')) ('count=' + $j.count)

    $r = Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_list_palettes' -Arguments @{} -Id 12
    $j = Get-DirectToolJson $r
    Check 'list_palettes: 136 palettes incl ocean/aurora/cobalt/hdr/agentblue' ($r.Status -eq 200 -and $j.ok -eq $true -and $j.count -eq 136 -and (@($j.palettes) -contains 'ocean') -and (@($j.palettes) -contains 'aurora') -and (@($j.palettes) -contains 'cobalt') -and (@($j.palettes) -contains 'hdr') -and (@($j.palettes) -contains 'agentblue') -and (@($j.palettes) -contains 'medcare') -and (@($j.palettes) -contains 'factory')) ('count=' + $j.count)

    $r = Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_list_templates' -Arguments @{} -Id 12
    $j = Get-DirectToolJson $r
    $tplNames = @($j.templates | ForEach-Object { $_.name })
    Check 'list_templates: 2225 templates incl kpi-dashboard-fhd/story-cover/compact-og/tpl-hero-classic/tpl-hero-4k-meadow/ind-healthcare-report' ($r.Status -eq 200 -and $j.ok -eq $true -and $j.count -eq 2225 -and ($tplNames -contains 'kpi-dashboard-fhd') -and ($tplNames -contains 'story-cover') -and ($tplNames -contains 'compact-og') -and ($tplNames -contains 'tpl-hero-classic') -and ($tplNames -contains 'tpl-hero-4k-meadow') -and ($tplNames -contains 'ind-healthcare-report')) ('count=' + $j.count)
    $tplMeta = @($j.templates | Where-Object { $_.name -eq 'kpi-dashboard-fhd' })[0]
    $indMeta = @($j.templates | Where-Object { $_.name -eq 'ind-healthcare-report' })[0]
    Check 'list_templates: industry metadata 1920x1080 healthcare' ($indMeta.width -eq 1920 -and $indMeta.height -eq 1080 -and $indMeta.industry -eq 'healthcare') ('meta=' + ($indMeta | ConvertTo-Json -Compress))

    $r = Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_list_industries' -Arguments @{} -Id 12
    $j = Get-DirectToolJson $r
    $indNames = @($j.industries | ForEach-Object { $_.code })
    Check 'list_industries: 70 industries incl healthcare/manufacturing/restaurant/ai/agriculture' ($r.Status -eq 200 -and $j.ok -eq $true -and $j.count -eq 70 -and ($indNames -contains 'healthcare') -and ($indNames -contains 'manufacturing') -and ($indNames -contains 'restaurant') -and ($indNames -contains 'ai') -and ($indNames -contains 'agriculture')) ('count=' + $j.count)

    $r = Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_auto_compose' -Arguments @{
        text = "标题：市中心医院门诊排班通知`n正文：门诊、住院、体检、医保窗口正常办理，请患者提前预约。"
        intent = '医院医疗通知'
        output_file = 'auto_industry_health.png'
        top = 3
    } -Id 21
    $j = Get-DirectToolJson $r
    Check 'auto_compose: detects healthcare industry and selects ind-healthcare-* template' ($r.Status -eq 200 -and $j.ok -eq $true -and $j.rendered -eq $true -and @($j.industries).Count -ge 1 -and ([string]$j.industries[0]).contains('healthcare') -and ([string]$j.selected.template).StartsWith('ind-healthcare-') -and ([string]$j.industry_line).contains('医疗健康')) ('industry=' + $j.industry_line + ' template=' + $j.selected.template)

    Check 'list_templates: kpi-dashboard-fhd metadata 1920x1080 cobalt style data-dashboard' ($tplMeta.width -eq 1920 -and $tplMeta.height -eq 1080 -and $tplMeta.theme -eq 'cobalt' -and $tplMeta.style -eq 'data-dashboard') ('meta=' + ($tplMeta | ConvertTo-Json -Compress))

    $r = Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_list_examples' -Arguments @{} -Id 13
    $j = Get-DirectToolJson $r
    $exNames = @($j.examples | ForEach-Object { $_.name })
    Check 'list_examples: 7 bundled examples' ($r.Status -eq 200 -and $j.ok -eq $true -and $exNames.Count -eq 7) ('names=' + ($exNames -join ','))

    $allEx = $true
    $exDetail = ''
    foreach ($n in $exNames) {
        $r = Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_get_example' -Arguments @{ name = $n } -Id 14
        $j = Get-DirectToolJson $r
        if ($r.Status -ne 200 -or $j.ok -ne $true -or [string]::IsNullOrWhiteSpace($j.script)) { $allEx = $false; $exDetail += ($n + ';') }
    }
    Check 'get_example: all 7 return runnable scripts' $allEx $exDetail

    $r = Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_get_example' -Arguments @{ name = 'missing_example' } -Id 15
    $j = Get-DirectToolJson $r
    Check 'get_example: unknown name -> error payload' ($r.Status -eq 200 -and ($r.Json.result.isError -eq $true -or $j.ok -eq $false)) ('body=' + $r.Body.Substring(0, [Math]::Min(160, $r.Body.Length)))

    $r = Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_language_reference' -Arguments @{ mode = 'cheatsheet' } -Id 16
    $j = Get-DirectToolJson $r
    Check 'language_reference cheatsheet: ok and non-trivial' ($r.Status -eq 200 -and $j.ok -eq $true -and ([string]$j.text).Length -gt 300) ('len=' + ([string]$j.text).Length)

    $r = Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_language_reference' -Arguments @{ mode = 'full' } -Id 17
    $j = Get-DirectToolJson $r
    Check 'language_reference full: longer than cheatsheet' ($r.Status -eq 200 -and $j.ok -eq $true -and ([string]$j.text).Length -gt 1500) ('len=' + ([string]$j.text).Length)

    # 3) Structured render tools ------------------------------------------
    $r = Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_render_card' -Arguments @{ style = 'hero'; theme = 'ocean'; title = 'MCP HTTP Card'; subtitle = 'Structured text to card'; body = "- Native MCP`n- 9 export formats"; tag = 'MCP'; author = 'Z-Studio'; footer = 'zpascal.net'; output_file = 'cards/card_hero.png' } -Id 20
    $j = Get-DirectToolJson $r
    $f = Join-Path $Ws 'cards\card_hero.png'
    Check 'render_card: hero PNG written' ($r.Status -eq 200 -and $r.Json.result.isError -eq $false -and $j.ok -eq $true -and (Test-Path -LiteralPath $f) -and (Get-Item -LiteralPath $f).Length -gt 5000 -and (Get-MagicKind $f) -eq 'png') ('count=' + $j.output_count)

    $r = Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_render_card' -Arguments @{ style = 'quote'; theme = 'sunset'; title = 'Quote Card'; quote = 'Programmatic image generation from plain text.'; author = 'Z-Studio'; date = '2026-12-26'; tag = 'QUOTE'; footer = 'zpascal.net'; output_file = 'cards/card_quote.webp'; format = 'webp'; quality = 88 } -Id 21
    $j = Get-DirectToolJson $r
    $f = Join-Path $Ws 'cards\card_quote.webp'
    Check 'render_card: quote WEBP written with quality' ($r.Status -eq 200 -and $j.ok -eq $true -and (Test-Path -LiteralPath $f) -and (Get-Item -LiteralPath $f).Length -gt 3000 -and (Get-MagicKind $f) -eq 'webp') ('file=' + $j.outputs[0].file)

    $r = Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_render_card' -Arguments @{ style = 'stat'; theme = 'dark'; title = 'Exports'; number = '9'; subtitle = 'image formats'; tag = 'STAT'; footer = 'zpascal.net'; output_file = 'cards/card_stat.jpg'; format = 'jpg'; quality = 85; matte = '#ffffff' } -Id 22
    $j = Get-DirectToolJson $r
    $f = Join-Path $Ws 'cards\card_stat.jpg'
    Check 'render_card: stat JPG written with matte' ($r.Status -eq 200 -and $j.ok -eq $true -and (Test-Path -LiteralPath $f) -and (Get-Item -LiteralPath $f).Length -gt 3000 -and (Get-MagicKind $f) -eq 'jpg') ('file=' + $j.outputs[0].file)

    $r = Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_render_card' -Arguments @{ template = 'story-cover'; title = 'Template Card'; subtitle = '1080x1920 preset'; tag = 'TPL'; output_file = 'cards/template_story.png' } -Id 22
    $j = Get-DirectToolJson $r
    $f = Join-Path $Ws 'cards\template_story.png'
    $pngW = 0; $pngH = 0
    if (Test-Path -LiteralPath $f) {
        $fs = [System.IO.File]::OpenRead($f)
        try {
            $hb = New-Object byte[] 24
            [void]$fs.Read($hb, 0, 24)
            $pngW = ([int]$hb[16] -shl 24) -bor ([int]$hb[17] -shl 16) -bor ([int]$hb[18] -shl 8) -bor [int]$hb[19]
            $pngH = ([int]$hb[20] -shl 24) -bor ([int]$hb[21] -shl 16) -bor ([int]$hb[22] -shl 8) -bor [int]$hb[23]
        } finally { $fs.Close() }
    }
    Check 'render_card: template story-cover auto size 1080x1920 PNG written' ($r.Status -eq 200 -and $j.ok -eq $true -and (Test-Path -LiteralPath $f) -and (Get-Item -LiteralPath $f).Length -gt 5000 -and (Get-MagicKind $f) -eq 'png' -and $pngW -eq 1080 -and $pngH -eq 1920) ('size=' + $pngW + 'x' + $pngH)

    $packItems = @(
        @{ style = 'hero'; theme = 'ocean'; title = 'Pack Hero'; subtitle = 'First item'; tag = 'PACK' },
        @{ style = 'blog'; theme = 'forest'; title = 'Pack Blog'; subtitle = 'Second item'; tag = 'BLOG' },
        @{ style = 'stat'; theme = 'sunset'; title = 'Pack Stat'; number = '4'; subtitle = 'items in pack' },
        @{ style = 'quote'; theme = 'candy'; title = 'Pack Quote'; quote = 'One call, four cards.'; author = 'Z-Studio' }
    )
    $r = Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_render_pack' -Arguments @{ items = $packItems; output_dir = 'pack_out'; dir = 'demo_pack'; prefix = 'item_'; theme = 'dark'; author = 'Z-Studio'; tag = 'PACK'; width = 800; height = 420 } -Id 23
    $j = Get-DirectToolJson $r
    $packFiles = @(Get-FilesIn (Join-Path $Ws 'pack_out'))
    Check 'render_pack: 4 item cards written' ($r.Status -eq 200 -and $j.ok -eq $true -and $packFiles.Count -eq 4 -and $j.output_count -eq 4) ('files=' + $packFiles.Count + ' out=' + $j.output_count)

    $imgs = @($packFiles | ForEach-Object { $_.FullName })
    $r = Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_fuse_images' -Arguments @{ images = $imgs; output_file = 'fuse/fused_grid.png'; layout = 'grid'; width = 1200; height = 630; cols = 2; gap = 16; pad = 18; radius = 18; theme = 'dark'; fit = 'cover' } -Id 24
    $j = Get-DirectToolJson $r
    $f = Join-Path $Ws 'fuse\fused_grid.png'
    Check 'fuse_images: grid layout collage written' ($r.Status -eq 200 -and $j.ok -eq $true -and (Test-Path -LiteralPath $f) -and (Get-Item -LiteralPath $f).Length -gt 5000 -and (Get-MagicKind $f) -eq 'png') ('count=' + $j.output_count)

    $r = Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_fuse_images' -Arguments @{ images = @($imgs[0], $imgs[1]); output_file = 'fuse/fused_overlay.webp'; layout = 'overlay'; width = 1000; height = 520; opacity = 0.85; mix = 0.6; blend = 'screen'; theme = 'ocean'; format = 'webp'; quality = 82 } -Id 25
    $j = Get-DirectToolJson $r
    $f = Join-Path $Ws 'fuse\fused_overlay.webp'
    Check 'fuse_images: overlay blend WEBP written' ($r.Status -eq 200 -and $j.ok -eq $true -and (Test-Path -LiteralPath $f) -and (Get-Item -LiteralPath $f).Length -gt 3000 -and (Get-MagicKind $f) -eq 'webp') ('count=' + $j.output_count)

    # 4) imlang_render: Alpha, all 9 formats, all 7 examples ---------------
    $alphaScript = "canvas 360x110 bg=transparent`nroundrect 6 6 348 98 r=28 grad=#22d3ee,#6366f1 angle=135 stroke=#ffffff strokew=3 shadow=16 shadowcolor=#000000 shadowopacity=0.35`ntext `"ALPHA`" 0 0 size=46 color=#ffffff align=1 maxw=348 shadow=true`nsave out=`"alpha/button.png`""
    $r = Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_render' -Arguments @{ script = $alphaScript; output_dir = 'render_alpha' } -Id 30
    $j = Get-DirectToolJson $r
    $f = Join-Path $Ws 'render_alpha\alpha\button.png'
    Check 'render: transparent canvas PNG keeps alpha channel (color type 4/6)' ($r.Status -eq 200 -and $j.ok -eq $true -and (Test-Path -LiteralPath $f) -and (Test-PngHasAlpha $f)) ('exists=' + (Test-Path -LiteralPath $f))

    $sceneScript = @"
canvas 900x420 theme=cyber
font dir="fonts"
font name="Tahoma" as="title"
text "Composite MCP scene" 40 30 size=40 color=#ffffff font="title"
arrow from="100,180" to="320,180" curve=-20 double=true label="flow"
callout "Agent output note" 360 120 w=300 h=90 target="320,180" accent=#facc15
hud 560 60 300 240 style=frame title="HUD" subtitle="scan + grid" text="v1.6" font="title"
save out="scene/composite.png"
"@
    $FontDir = Join-Path $RepoRoot 'demos\fonts'
    $r = Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_render' -Arguments @{ script = $sceneScript; output_dir = 'render_scene'; font_dir = $FontDir } -Id 30
    $j = Get-DirectToolJson $r
    $sceneFile = Join-Path $Ws 'render_scene\scene\composite.png'
    Check 'render: candidate font_dir + arrow/callout/hud composite scene PNG written' ($r.Status -eq 200 -and $j.ok -eq $true -and (Test-Path -LiteralPath $sceneFile) -and (Get-Item -LiteralPath $sceneFile).Length -gt 5000) ('exists=' + (Test-Path -LiteralPath $sceneFile))
    $expExample = Get-DirectToolJson (Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_get_example' -Arguments @{ name = 'export_all' } -Id 31)
    $r = Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_render' -Arguments @{ script = $expExample.script; output_dir = 'render_all' } -Id 32
    $j = Get-DirectToolJson $r
    $allOut = @(Get-FilesIn (Join-Path $Ws 'render_all'))
    $allExt = @($allOut | ForEach-Object { $_.Extension.TrimStart('.').ToLowerInvariant() } | Sort-Object -Unique)
    $needExt = @('bmp', 'gif', 'jpg', 'png', 'tga', 'webp')
    $missingExt = @($needExt | Where-Object { $allExt -notcontains $_ })
    Check 'render: exportall writes 9 files covering png/webp/jpg/bmp/gif/tga' ($r.Status -eq 200 -and $j.ok -eq $true -and $allOut.Count -eq 9 -and $missingExt.Count -eq 0) ('count=' + $allOut.Count + ' ext=' + ($allExt -join ','))

    $allExamplesOk = $true
    $exFail = ''
    $exIdx = 0
    foreach ($n in $exNames) {
        $ex = Get-DirectToolJson (Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_get_example' -Arguments @{ name = $n } -Id 40)
        $outDir = 'ex_' + $n
        $r = Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_render' -Arguments @{ script = $ex.script; output_dir = $outDir } -Id (41 + $exIdx) -TimeoutSec 180
        $j = Get-DirectToolJson $r
        $outs = @(Get-FilesIn (Join-Path $Ws $outDir))
        if ($r.Status -ne 200 -or $r.Json.result.isError -eq $true -or $j.ok -ne $true -or $outs.Count -lt 1) {
            $allExamplesOk = $false
            $exFail += ($n + '(out=' + $outs.Count + ');')
        }
        $exIdx++
    }
    Check 'render: all 7 bundled examples run end-to-end' $allExamplesOk $exFail

    $r = Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_render' -Arguments @{ script = ''; output_file = 'x.png' } -Id 60
    Check 'render: empty script -> isError' ($r.Status -eq 200 -and $r.Json.result.isError -eq $true) ('status=' + $r.Status)

    $r = Call-McpTool -Url $mcpUrl -Token $McpToken -Name 'imlang_render' -Arguments @{ script = 'card style=hero title="Bad Format" out="bad.png"'; output_dir = 'render_bad'; format = 'not_a_format' } -Id 61
    $j = Get-DirectToolJson $r
    Check 'render: invalid format rejected with error' ($r.Status -eq 200 -and $r.Json.result.isError -eq $true) ('body=' + $r.Body.Substring(0, [Math]::Min(200, $r.Body.Length)))

    # 5) stdio transport ---------------------------------------------------
    $stdioReq = Join-Path $Work 'stdio_req.jsonl'
    $stdioOutFile = Join-Path $Work 'stdio_out.jsonl'
    $stdioErrFile = Join-Path $Work 'stdio_err.txt'
    $stdioReqLines = @(
        '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"stdio-test","version":"1"}}}',
        '{"jsonrpc":"2.0","method":"notifications/initialized","params":{}}',
        '{"jsonrpc":"2.0","id":2,"method":"tools/list","params":{}}',
        '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"imlang_render_card","arguments":{"style":"hero","theme":"ocean","title":"Stdio Card","subtitle":"over stdin","tag":"STDIO","output_file":"stdio_card.png"}}}',
        '{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"no_such_tool","arguments":{}}}'
    )
    [System.IO.File]::WriteAllText($stdioReq, (($stdioReqLines -join "`n") + "`n"), (New-Object System.Text.UTF8Encoding($false)))
    New-Item -ItemType Directory -Force -Path (Join-Path $Work 'stdio_ws') | Out-Null
    $stdioProc = Start-Process -FilePath $Exe -PassThru -WindowStyle Hidden `
        -ArgumentList ('--stdio --workspace "' + (Join-Path $Work 'stdio_ws') + '"') `
        -RedirectStandardInput $stdioReq -RedirectStandardOutput $stdioOutFile -RedirectStandardError $stdioErrFile
    $stdioProc.WaitForExit(20000) | Out-Null
    $stdioOut = Read-SharedText $stdioOutFile
    $stdioErr = Read-SharedText $stdioErrFile
    $stdioLines = @($stdioOut -split "`r?`n" | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
    $parsedAll = $true
    foreach ($ln in $stdioLines) { try { $null = $ln | ConvertFrom-Json } catch { $parsedAll = $false } }
    $sInit = $null; $sList = $null; $sCall = $null; $sBad = $null; $sNotif = $null
    foreach ($ln in $stdioLines) {
        $o = $ln | ConvertFrom-Json
        $oid = [string]$o.id
        if ([string]::IsNullOrWhiteSpace($oid)) { $sNotif = $o; continue }
        if ($oid -eq '1') { $sInit = $o }
        elseif ($oid -eq '2') { $sList = $o }
        elseif ($oid -eq '3') { $sCall = $o }
        elseif ($oid -eq '4') { $sBad = $o }
    }
    $stdioFile = Join-Path $Work 'stdio_ws\stdio_card.png'
    Check 'stdio: stdout is pure newline-delimited JSON (4 replies, no notification reply)' ($parsedAll -and $stdioLines.Count -eq 4 -and $null -ne $sInit -and $null -eq $sNotif) ('lines=' + $stdioLines.Count)
    Check 'stdio: initialize + tools/list (16) work' ($null -ne $sInit.result.serverInfo.name -and $sInit.result.serverInfo.name -eq 'imlang-mcp' -and @($sList.result.tools).Count -eq 16) ('tools=' + @($sList.result.tools).Count)
    Check 'stdio: imlang_render_card writes PNG' ($null -ne $sCall -and $sCall.result.isError -eq $false -and (Test-Path -LiteralPath $stdioFile) -and (Get-Item -LiteralPath $stdioFile).Length -gt 5000 -and (Get-MagicKind $stdioFile) -eq 'png') ('file=' + (Test-Path -LiteralPath $stdioFile))
    Check 'stdio: unknown tool -> isError true' ($null -ne $sBad -and $sBad.result.isError -eq $true)

    # 6) Z-AgentHub integration -------------------------------------------
    $hubCfgSrc = Join-Path $AgentHubDir 'z_agenthub.json'
    if (-not (Test-Path -LiteralPath $hubCfgSrc -PathType Leaf)) {
        $hubCfgSrc = Join-Path $AgentHubDir 'z_agenthub.example.json'
    }
    $hubCfg = [System.IO.File]::ReadAllText($hubCfgSrc, [System.Text.Encoding]::UTF8) | ConvertFrom-Json
    $hubCfg.workspace = $HubWs
    $hubCfg.deployment.host = '127.0.0.1'
    $hubCfg.deployment.port = $HubPort
    $hubCfg.deployment.auth = @{
        enabled = $true
        tokens = @(
            @{ token = $HubToken; user = 'admin'; role = 'admin'; tenant = 'default' }
        )
    }
    $hubCfg.context.memory_file = Join-Path $HubWs '.z_agenthub\memory.jsonl'
    $hubCfg.context.plan_file = Join-Path $HubWs '.z_agenthub\plan.json'
    $hubCfg.context.audit_file = Join-Path $HubWs '.z_agenthub\audit.jsonl'
    $hubCfg.evaluation.trace_file = Join-Path $HubWs '.z_agenthub\traces.jsonl'
    $hubCfg.evaluation.report_dir = Join-Path $HubWs '.z_agenthub\reports'
    if ($null -eq $hubCfg.PSObject.Properties['sources'] -or $null -eq $hubCfg.sources) {
        $hubCfg | Add-Member -NotePropertyName sources -NotePropertyValue ([pscustomobject]@{}) -Force
    }
    $mcpServerCfg = [pscustomobject]@{
        id = 'imlang'
        language = 'pascal'
        transport = 'http'
        url = $mcpUrl
        headers = @{ Authorization = ('Bearer ' + $McpToken) }
        risk = 'execute'
        timeout_s = 120
    }
    $hubCfg.sources | Add-Member -NotePropertyName mcp_servers -NotePropertyValue @($mcpServerCfg) -Force
    $hubCfgPath = Join-Path $Work 'agenthub.imlang.json'
    $hubJsonText = $hubCfg | ConvertTo-Json -Depth 40
    [System.IO.File]::WriteAllText($hubCfgPath, $hubJsonText, (New-Object System.Text.UTF8Encoding($false)))

    $hubScript = Join-Path $AgentHubDir 'src\hub_server.py'
    $hubProc = Start-Process -FilePath $PythonExe -PassThru -WindowStyle Hidden `
        -ArgumentList @('-X', 'utf8', $hubScript, '--config', $hubCfgPath, '--quiet') `
        -RedirectStandardOutput $hubOut -RedirectStandardError $hubErr -WorkingDirectory $AgentHubDir
    $hubUp = $false
    $hubDeadline = (Get-Date).AddSeconds(30)
    while ((Get-Date) -lt $hubDeadline) {
        try {
            $hr = Invoke-HttpJson -Method 'GET' -Url ($hubBase + '/api/health') -Token $HubToken -TimeoutSec 5
            if ($hr.Status -eq 200 -and $hr.Json.ok -eq $true) { $hubUp = $true; break }
        }
        catch { }
        Start-Sleep -Milliseconds 300
    }
    $hubErrTail = ''
    try { $hubErrTail = Read-SharedText $hubErr } catch { $hubErrTail = '' }
    Check 'agenthub: hub HTTP server up with auth' $hubUp ('stderr=' + $hubErrTail.Substring(0, [Math]::Min(300, $hubErrTail.Length)))

    if ($hubUp) {
        $hr = Invoke-HttpJson -Method 'GET' -Url ($hubBase + '/api/tools') -Token $HubToken
        $apiTools = @()
        if ($null -ne $hr.Json) {
            if ($null -ne $hr.Json.tools) { $apiTools = @($hr.Json.tools | ForEach-Object { if ($_ -is [string]) { $_ } else { $_.name } }) }
            elseif ($hr.Json -is [array]) { $apiTools = @($hr.Json | ForEach-Object { if ($_ -is [string]) { $_ } else { $_.name } }) }
        }
        $missingHub = @()
        foreach ($s in $expected) {
            $n = 'mcp__imlang__' + $s
            if ($apiTools -notcontains $n) { $missingHub += $n }
        }
        Check 'agenthub /api/tools: registers 11 mcp__imlang__* tools' ($hr.Status -eq 200 -and $missingHub.Count -eq 0) ('missing=' + ($missingHub -join ',') + ' got=' + $apiTools.Count)

        $r = Mcp-Post -Url $hubMcp -Token $HubToken -Payload $initPayload
        Check 'agenthub /mcp initialize: serverInfo z-agenthub' ($r.Status -eq 200 -and $r.Json.result.serverInfo.name -eq 'z-agenthub') ('status=' + $r.Status)

        $r = Mcp-Post -Url $hubMcp -Token $HubToken -Payload @{ jsonrpc = '2.0'; id = 12; method = 'tools/list' }
        $hubToolNames = @()
        if ($null -ne $r.Json.result) { $hubToolNames = @($r.Json.result.tools | ForEach-Object { $_.name }) }
        $missingHub2 = @()
        foreach ($s in $expected) {
            $n = 'mcp__imlang__' + $s
            if ($hubToolNames -notcontains $n) { $missingHub2 += $n }
        }
        Check 'agenthub /mcp tools/list: exposes 11 imlang tools via Hub' ($r.Status -eq 200 -and $missingHub2.Count -eq 0) ('missing=' + ($missingHub2 -join ','))

        $r = Call-McpTool -Url $hubMcp -Token $HubToken -Name 'mcp__imlang__imlang_capabilities' -Arguments @{} -Id 13
        $hc = Get-HubInnerJson $r
        Check 'agenthub /mcp -> imlang_capabilities returns ok + 9 formats' ($r.Status -eq 200 -and $r.Json.result.isError -eq $false -and $null -ne $hc -and $hc.ok -eq $true -and @($hc.formats).Count -eq 9) ('body=' + $r.Body.Substring(0, [Math]::Min(240, $r.Body.Length)))

        $r = Call-McpTool -Url $hubMcp -Token $HubToken -Name 'mcp__imlang__imlang_render_card' -Arguments @{ style = 'glass'; theme = 'cyber'; title = 'Hub Proxied Card'; subtitle = 'Rendered through Z-AgentHub'; tag = 'AGENTHUB'; footer = 'zpascal.net'; output_file = 'hub_card.png' } -Id 14
        $hc2 = Get-HubInnerJson $r
        $hubFile = Join-Path $Ws 'hub_card.png'
        Check 'agenthub /mcp -> imlang_render_card writes PNG via Hub proxy' ($r.Status -eq 200 -and $r.Json.result.isError -eq $false -and $null -ne $hc2 -and $hc2.ok -eq $true -and (Test-Path -LiteralPath $hubFile) -and (Get-Item -LiteralPath $hubFile).Length -gt 5000 -and (Get-MagicKind $hubFile) -eq 'png') ('exists=' + (Test-Path -LiteralPath $hubFile) + ' body=' + $r.Body.Substring(0, [Math]::Min(200, $r.Body.Length)))

        $r = Call-McpTool -Url $hubMcp -Token $HubToken -Name 'mcp__imlang__imlang_render_pack' -Arguments @{ items = @(@{ style = 'hero'; title = 'Hub Pack A' }, @{ style = 'minimal'; title = 'Hub Pack B' }); output_dir = 'hub_pack'; dir = 'p'; prefix = 'c_'; width = 640; height = 360 } -Id 15
        $hc3 = Get-HubInnerJson $r
        $hubPackFiles = @(Get-FilesIn (Join-Path $Ws 'hub_pack'))
        Check 'agenthub /mcp -> imlang_render_pack writes 2 cards' ($r.Status -eq 200 -and $r.Json.result.isError -eq $false -and $null -ne $hc3 -and $hc3.ok -eq $true -and $hubPackFiles.Count -eq 2) ('files=' + $hubPackFiles.Count)
    }
}
finally {
    foreach ($proc in @($stdioProc, $mcpProc, $hubProc)) {
        if ($null -ne $proc) {
            try { if (-not $proc.HasExited) { $proc.Kill() } } catch { }
        }
    }
    Start-Sleep -Milliseconds 200
    if (-not $KeepWork) {
        try { Remove-Item -LiteralPath $Work -Recurse -Force -ErrorAction SilentlyContinue } catch { }
    }
}

Write-Host ''
Write-Host ('PASS=' + $script:Pass + '  FAIL=' + $script:Fail)
if ($script:Fail -gt 0) {
    Write-Host 'FAILED CHECKS:'
    foreach ($fl in $script:FailLines) { Write-Host ('  - ' + $fl) }
    exit 1
}
exit 0




