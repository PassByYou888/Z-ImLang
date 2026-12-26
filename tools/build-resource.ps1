param(
  [string]$RepoRoot = '',
  [string]$WindRes = ''
)
# Compiles assets\imlang.rc (icon + version metadata) into assets\imlang.res
# so every FPC-built executable can embed it with {$R ...\assets\imlang.res}.
$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($RepoRoot)) {
  $RepoRoot = Split-Path -Parent $PSScriptRoot
}
$assets = Join-Path $RepoRoot 'assets'
$rc = Join-Path $assets 'imlang.rc'
$res = Join-Path $assets 'imlang.res'
if (-not (Test-Path -LiteralPath $rc)) { throw "Resource script not found: $rc" }
if ([string]::IsNullOrWhiteSpace($WindRes) -or -not (Test-Path -LiteralPath $WindRes)) {
  $cmd = Get-Command windres.exe -ErrorAction SilentlyContinue
  if ($null -eq $cmd) { throw "windres.exe not found. Pass -WindRes <path>." }
  $WindRes = $cmd.Source
}
Push-Location $assets
try {
  & $WindRes -i 'imlang.rc' -o 'imlang.res' -O coff
  if ($LASTEXITCODE -ne 0) { throw "windres failed with exit code $LASTEXITCODE" }
} finally {
  Pop-Location
}
if (-not (Test-Path -LiteralPath $res)) { throw "Resource output missing: $res" }
$item = Get-Item -LiteralPath $res
Write-Output ("RESOURCE_OK " + $item.FullName + " " + $item.Length + " bytes")