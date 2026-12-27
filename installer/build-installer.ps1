param(
  [Parameter(Mandatory=$true)][string]$IsccPath,
  [string]$RepoRoot = '',
  [Parameter(Mandatory=$true)][string]$WorkbenchExe,
  [Parameter(Mandatory=$true)][string]$CliExe,
  [Parameter(Mandatory=$true)][string]$McpExe,
  [string]$OutputDir = '',
  [string]$Version = '1.6.1',
  [string]$AppIcon = '',
  [string]$AgentHubDir = '',
  [string]$PythonDir = '',
  [string]$FontBuilderExe = ''
)
# Stages the app + CLI + MCP server + icon + docs + examples + bundled
# Z-AgentHub runtime and Python runtime, then builds the Inno Setup installer.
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

# Locate the Z-AgentHub checkout (clean tracked snapshot + compiled desktop exe).
function Test-AgentHubDir([string]$Dir) {
  if ([string]::IsNullOrWhiteSpace($Dir)) { return $false }
  if (-not (Test-Path -LiteralPath $Dir)) { return $false }
  return (Test-Path -LiteralPath (Join-Path $Dir 'src\hub_mcp_server.py')) -and
         (Test-Path -LiteralPath (Join-Path $Dir 'bin\ZAgentHub.Desktop.exe'))
}
if ([string]::IsNullOrWhiteSpace($AgentHubDir)) {
  $candidates = New-Object System.Collections.Generic.List[string]
  if (-not [string]::IsNullOrWhiteSpace($env:Z_AGENTHUB_DIR)) { $candidates.Add($env:Z_AGENTHUB_DIR) }
  $parent = Split-Path -Parent $RepoRoot
  $candidates.Add((Join-Path $parent 'Z-AgentHub'))
  $candidates.Add((Join-Path (Split-Path -Parent $parent) 'Z-AgentHub'))
  foreach ($c in $candidates) {
    if (Test-AgentHubDir $c) { $AgentHubDir = $c; break }
  }
}
if (-not (Test-AgentHubDir $AgentHubDir)) {
  throw "Z-AgentHub checkout with src\hub_mcp_server.py and bin\ZAgentHub.Desktop.exe not found. Pass -AgentHubDir <repo>."
}
$AgentHubDir = (Resolve-Path -LiteralPath $AgentHubDir).Path

# Locate a relocatable Python runtime (Python 3.10+; Z-AgentHub core is stdlib-only).
if ([string]::IsNullOrWhiteSpace($PythonDir)) {
  $pyCandidates = New-Object System.Collections.Generic.List[string]
  if (-not [string]::IsNullOrWhiteSpace($env:Z_IMLANG_PYTHON_DIR)) { $pyCandidates.Add($env:Z_IMLANG_PYTHON_DIR) }
  if (-not [string]::IsNullOrWhiteSpace($env:Z_AGENTHUB_PYTHON_DIR)) { $pyCandidates.Add($env:Z_AGENTHUB_PYTHON_DIR) }
  $parent = Split-Path -Parent $RepoRoot
  $pyCandidates.Add((Join-Path $parent 'Z-Studio\dist\bundle-tools\python'))
  $pyCandidates.Add((Join-Path $parent 'Z-Studio\tools\bundle-tools\python'))
  foreach ($c in $pyCandidates) {
    if ((Test-Path -LiteralPath (Join-Path $c 'python.exe')) -and
        (Test-Path -LiteralPath (Join-Path $c 'Lib\os.py'))) { $PythonDir = $c; break }
  }
}
if ([string]::IsNullOrWhiteSpace($PythonDir) -or
    -not (Test-Path -LiteralPath (Join-Path $PythonDir 'python.exe'))) {
  throw "Bundled Python runtime not found. Pass -PythonDir <dir containing python.exe and Lib\os.py>."
}
$PythonDir = (Resolve-Path -LiteralPath $PythonDir).Path

$template = Join-Path $RepoRoot 'installer\agenthub\z_agenthub.template.json'
$workspaceRule = Join-Path $RepoRoot 'installer\agenthub\workspace\Z-AGENTHUB.md'
if (-not (Test-Path -LiteralPath $template)) { throw "Missing installer\agenthub\z_agenthub.template.json" }
if (-not (Test-Path -LiteralPath $workspaceRule)) { throw "Missing installer\agenthub\workspace\Z-AGENTHUB.md" }

$stage = Join-Path ([IO.Path]::GetTempPath()) ("imlang_stage_" + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $stage | Out-Null
try {
  Copy-Item -LiteralPath $WorkbenchExe -Destination (Join-Path $stage 'Z.ImLang.Workbench.exe') -Force
  Copy-Item -LiteralPath $CliExe -Destination (Join-Path $stage 'imlang-cli.exe') -Force
  Copy-Item -LiteralPath $McpExe -Destination (Join-Path $stage 'imlang-mcp.exe') -Force
  if ([string]::IsNullOrWhiteSpace($FontBuilderExe)) {
    $fbCandidates = New-Object System.Collections.Generic.List[string]
    if (-not [string]::IsNullOrWhiteSpace($env:Z_FONTBUILDER_CLI)) { $fbCandidates.Add($env:Z_FONTBUILDER_CLI) }
    $fbCandidates.Add((Join-Path (Split-Path -Parent $RepoRoot) 'Z-FontBuilder\demos\lazarus\Binary\zfontbuilder-cli.exe'))
    $fbCandidates.Add((Join-Path (Split-Path -Parent $RepoRoot) 'Z-FontBuilder\release\stage\Z-FontBuilder-1.1.2\zfontbuilder-cli.exe'))
    $fbCandidates.Add((Join-Path (Split-Path -Parent $RepoRoot) 'Z-FontBuilder\release\stage\Z-FontBuilder-1.1.0\zfontbuilder-cli.exe'))
    foreach ($c in $fbCandidates) {
      if (-not [string]::IsNullOrWhiteSpace($c) -and (Test-Path -LiteralPath $c)) { $FontBuilderExe = $c; break }
    }
  }
  if ([string]::IsNullOrWhiteSpace($FontBuilderExe) -or -not (Test-Path -LiteralPath $FontBuilderExe)) {
    throw "External Z-FontBuilder CLI (zfontbuilder-cli.exe) not found. Pass -FontBuilderExe <path> or set Z_FONTBUILDER_CLI."
  }
  New-Item -ItemType Directory -Force -Path (Join-Path $stage 'tools') | Out-Null
  Copy-Item -LiteralPath $FontBuilderExe -Destination (Join-Path $stage 'tools\zfontbuilder-cli.exe') -Force
  $ico = if ($AppIcon -ne '') { $AppIcon } else { Join-Path $RepoRoot 'assets\imlang.ico' }
  if (-not (Test-Path -LiteralPath $ico)) { throw "Icon not found: $ico" }
  Copy-Item -LiteralPath $ico -Destination (Join-Path $stage 'imlang.ico') -Force
  foreach ($f in @('README.md','README_en.md','LICENSE','LICENSE_OVERVIEW.md','THIRD_PARTY_NOTICES.md','PLATFORM_COMPATIBILITY.md','llms.txt')) {
    $src = Join-Path $RepoRoot $f
    if (Test-Path -LiteralPath $src) { Copy-Item -LiteralPath $src -Destination (Join-Path $stage $f) -Force }
  }
  New-Item -ItemType Directory -Force -Path (Join-Path $stage 'docs') | Out-Null
  foreach ($f in @('LANGUAGE_REFERENCE.md','API.md','MCP_API.md','MCP_PRODUCT_DESIGN.md','UI_DESIGN.md','UI_PRODUCT_DESIGN.md','Z_AGENTHUB_INTEGRATION.md')) {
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
  # v1.5 sample photos and bundled .zFont for installed examples (../samples, ../fonts)
  $sampDir = Join-Path $RepoRoot 'demos\samples'
  if (Test-Path -LiteralPath $sampDir) {
    New-Item -ItemType Directory -Force -Path (Join-Path $stage 'samples') | Out-Null
    Copy-Item -Path (Join-Path $sampDir '*') -Destination (Join-Path $stage 'samples') -Force
  }
  $fontDir = Join-Path $RepoRoot 'demos\fonts'
  if (Test-Path -LiteralPath $fontDir) {
    New-Item -ItemType Directory -Force -Path (Join-Path $stage 'fonts') | Out-Null
    Copy-Item -Path (Join-Path $fontDir '*') -Destination (Join-Path $stage 'fonts') -Force
  }

  # Studio 1.5 built-in card style thumbnails (loaded at runtime from <exe>\data\thumbs)
  $thumbDir = Join-Path $RepoRoot 'demos\lazarus\_343_ImLangWorkbench\data\thumbs'
  New-Item -ItemType Directory -Force -Path (Join-Path $stage 'data\thumbs') | Out-Null
  if (Test-Path -LiteralPath $thumbDir) {
    Copy-Item -Path (Join-Path $thumbDir '*.png') -Destination (Join-Path $stage 'data\thumbs') -Force
  }

  # -------------------------------------------------------------------------
  # Bundled Z-AgentHub runtime: clean tracked snapshot from git HEAD +
  # freshly built desktop exe + Z.ImLang MCP stdio template + workspace rule.
  # -------------------------------------------------------------------------
  $agentStage = Join-Path $stage 'agenthub'
  New-Item -ItemType Directory -Force -Path (Join-Path $agentStage 'bin') | Out-Null
  New-Item -ItemType Directory -Force -Path (Join-Path $agentStage 'workspace\outputs') | Out-Null
  $archiveZip = Join-Path ([IO.Path]::GetTempPath()) ("imlang_agenthub_" + [Guid]::NewGuid().ToString('N') + ".zip")
  try {
    & git -C $AgentHubDir archive --format=zip -o $archiveZip HEAD `
        src benchmarks assets LICENSES docs `
        README.md README_en.md LICENSE LICENSE_OVERVIEW.md THIRD_PARTY_NOTICES.md `
        requirements.txt llms.txt z_agenthub.example.json
    if ($LASTEXITCODE -ne 0) { throw "git archive Z-AgentHub failed with exit code $LASTEXITCODE" }
    Expand-Archive -LiteralPath $archiveZip -DestinationPath $agentStage -Force
  } finally {
    if (Test-Path -LiteralPath $archiveZip) { Remove-Item -LiteralPath $archiveZip -Force }
  }
  Copy-Item -LiteralPath (Join-Path $AgentHubDir 'bin\ZAgentHub.Desktop.exe') -Destination (Join-Path $agentStage 'bin\ZAgentHub.Desktop.exe') -Force
  Copy-Item -LiteralPath $template -Destination (Join-Path $agentStage 'z_agenthub.template.json') -Force
  Copy-Item -LiteralPath $workspaceRule -Destination (Join-Path $agentStage 'workspace\Z-AGENTHUB.md') -Force
  Set-Content -Encoding ASCII -LiteralPath (Join-Path $agentStage 'workspace\outputs\.keep') -Value 'Z.ImLang MCP output workspace'

  # -------------------------------------------------------------------------
  # Bundled Python runtime: <app>\tools\python\python.exe, detected by the
  # Z-AgentHub desktop launcher (..\..\tools\python\python.exe).
  # -------------------------------------------------------------------------
  $toolsStage = Join-Path $stage 'tools\python'
  New-Item -ItemType Directory -Force -Path $toolsStage | Out-Null
  Get-ChildItem -LiteralPath $PythonDir -Force | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $toolsStage $_.Name) -Recurse -Force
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
  Write-Output ("BUNDLED_AGENTHUB " + $AgentHubDir)
  Write-Output ("BUNDLED_PYTHON " + $PythonDir)
} finally {
  Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue
}