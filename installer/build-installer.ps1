param(
  [Parameter(Mandatory=$true)][string]$IsccPath,
  [string]$RepoRoot = '',
  [Parameter(Mandatory=$true)][string]$WorkbenchExe,
  [Parameter(Mandatory=$true)][string]$CliExe,
  [Parameter(Mandatory=$true)][string]$McpExe,
  [string]$OutputDir = '',
  [string]$Version = '1.3.0',
  [string]$AppIcon = ''
)
# Stages the app + CLI + MCP server + icon + docs + examples and builds the Inno Setup installer.
# No machine-specific drive paths are stored in the repository files: every
# path is supplied as a parameter or derived from the repository layout.
$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($RepoRoot)) {
  # $PSScriptRoot is not available in param defaults under Windows PowerShell 5.1 -File; resolve here instead.
  $RepoRoot = Split-Path -Parent $PSScriptRoot
}
if (-not (Test-Path -LiteralPath $IsccPath)) { throw "ISCC not found: $IsccPath" }
if (-not (Test-Path -LiteralPath $WorkbenchExe)) { throw "Workbench exe not found: $WorkbenchExe" }
if (-not (Test-Path -LiteralPath $CliExe)) { throw "CLI exe not found: $CliExe" }
if (-not (Test-Path -LiteralPath $McpExe)) { throw "MCP exe not found: $McpExe" }
$RepoRoot = (Resolve-Path -LiteralPath $RepoRoot).Path
if ($OutputDir -eq '') { $OutputDir = Join-Path $RepoRoot 'release' }
New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null
$OutputDir = (Resolve-Path -LiteralPath $OutputDir).Path
$stage = Join-Path ([IO.Path]::GetTempPath()) ("imlang_stage_" + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $stage | Out-Null
try {
  Copy-Item -LiteralPath $WorkbenchExe -Destination (Join-Path $stage 'Z.ImLang.Workbench.exe') -Force
  Copy-Item -LiteralPath $CliExe -Destination (Join-Path $stage 'imlang-cli.exe') -Force
  Copy-Item -LiteralPath $McpExe -Destination (Join-Path $stage 'imlang-mcp.exe') -Force
  $ico = if ($AppIcon -ne '') { $AppIcon } else { Join-Path $RepoRoot 'assets\imlang.ico' }
  if (-not (Test-Path -LiteralPath $ico)) { throw "Icon not found: $ico" }
  Copy-Item -LiteralPath $ico -Destination (Join-Path $stage 'imlang.ico') -Force
  foreach ($f in @('README.md','README_en.md','LICENSE','LICENSE_OVERVIEW.md','THIRD_PARTY_NOTICES.md','PLATFORM_COMPATIBILITY.md','llms.txt')) {
    $src = Join-Path $RepoRoot $f
    if (Test-Path -LiteralPath $src) { Copy-Item -LiteralPath $src -Destination (Join-Path $stage $f) -Force }
  }
  New-Item -ItemType Directory -Force -Path (Join-Path $stage 'docs') | Out-Null
  foreach ($f in @('LANGUAGE_REFERENCE.md','API.md','MCP_API.md','MCP_PRODUCT_DESIGN.md','UI_DESIGN.md','UI_PRODUCT_DESIGN.md')) {
    $src = Join-Path $RepoRoot "docs\$f"
    if (Test-Path -LiteralPath $src) { Copy-Item -LiteralPath $src -Destination (Join-Path $stage "docs\$f") -Force }
  }
  New-Item -ItemType Directory -Force -Path (Join-Path $stage 'integrations\z-agenthub') | Out-Null
  foreach ($f in @('README.md','z_agenthub.imlang.json')) {
    $src = Join-Path $RepoRoot "integrations\z-agenthub\$f"
    if (Test-Path -LiteralPath $src) { Copy-Item -LiteralPath $src -Destination (Join-Path $stage "integrations\z-agenthub\$f") -Force }
  }
  New-Item -ItemType Directory -Force -Path (Join-Path $stage 'examples') | Out-Null
  $exDir = Join-Path $RepoRoot 'demos\lazarus\_343_ImLangWorkbench\data\examples'
  if (Test-Path -LiteralPath $exDir) {
    Copy-Item -Path (Join-Path $exDir '*.ims') -Destination (Join-Path $stage 'examples') -Force
  }
  # Studio 2.0 built-in card style thumbnails (loaded at runtime from <exe>\data\thumbs)
  $thumbDir = Join-Path $RepoRoot 'demos\lazarus\_343_ImLangWorkbench\data\thumbs'
  New-Item -ItemType Directory -Force -Path (Join-Path $stage 'data\thumbs') | Out-Null
  if (Test-Path -LiteralPath $thumbDir) {
    Copy-Item -Path (Join-Path $thumbDir '*.png') -Destination (Join-Path $stage 'data\thumbs') -Force
  }
  # command-line convenience wrapper
  @"
@echo off
rem Z.ImLang command line wrapper: file.ims [extra options]
"%~dp0imlang-cli.exe" -f %* 
"@ | Set-Content -Encoding ASCII (Join-Path $stage 'imlang.cmd')
  # MCP server convenience wrapper (stdio by default; pass client arguments, e.g. --http 127.0.0.1:19892 --token demo)
  @"
@echo off
rem Z.ImLang native MCP server wrapper: pass arguments through, e.g. --http 127.0.0.1:19892 --token demo
"%~dp0imlang-mcp.exe" %*
"@ | Set-Content -Encoding ASCII (Join-Path $stage 'imlang-mcp.cmd')
  $iss = Join-Path $RepoRoot 'installer\imlang.iss'
  $args = @(
    "/DAppVersion=$Version",
    "/DStageDir=$stage",
    "/DOutputDir=$OutputDir",
    "/DAppIcon=$ico",
    $iss
  )
  & $IsccPath @args
  if ($LASTEXITCODE -ne 0) { throw "ISCC failed with exit code $LASTEXITCODE" }
  $setup = Join-Path $OutputDir ("Z.ImLang-Workbench-Setup-$Version.exe")
  if (-not (Test-Path -LiteralPath $setup)) { throw "Expected installer missing: $setup" }
  $info = Get-Item -LiteralPath $setup
  Write-Output ("INSTALLER_OK " + $info.FullName + " " + $info.Length + " bytes")
} finally {
  Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue
}