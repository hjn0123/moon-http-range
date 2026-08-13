param(
  [string]$MoonBin,
  [string]$TargetDir
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$ProjectRoot = Split-Path -Parent $PSScriptRoot

function Resolve-MoonExecutable {
  if ($MoonBin) {
    if (-not (Test-Path -LiteralPath $MoonBin -PathType Leaf)) {
      throw "MoonBit executable from -MoonBin does not exist: $MoonBin"
    }
    return (Resolve-Path -LiteralPath $MoonBin).Path
  }

  if ($env:MOON_BIN) {
    if (-not (Test-Path -LiteralPath $env:MOON_BIN -PathType Leaf)) {
      throw "MoonBit executable from MOON_BIN does not exist: $env:MOON_BIN"
    }
    return (Resolve-Path -LiteralPath $env:MOON_BIN).Path
  }

  $command = Get-Command moon -ErrorAction SilentlyContinue
  if ($command) {
    return $command.Source
  }

  $fallback = "D:\Moonbit\bin\moon.exe"
  if (Test-Path -LiteralPath $fallback -PathType Leaf) {
    return $fallback
  }

  throw "MoonBit executable not found via -MoonBin, MOON_BIN, PATH, or fallback"
}

function Invoke-Checked {
  param(
    [string]$Label,
    [scriptblock]$Command
  )

  Write-Host "==> $Label"
  & $Command
  if ($LASTEXITCODE -ne 0) {
    throw "$Label failed with exit code $LASTEXITCODE"
  }
}

$ResolvedMoon = Resolve-MoonExecutable
if (-not $TargetDir) {
  $WorkspaceRoot = Split-Path -Parent (Split-Path -Parent $ProjectRoot)
  $TargetDir = Join-Path $WorkspaceRoot ".codex-build-project14"
}

Push-Location $ProjectRoot
try {
  Write-Host "MoonBit: $ResolvedMoon"
  Write-Host "Target directory: $TargetDir"

  Invoke-Checked "moon version" { & $ResolvedMoon version }
  Invoke-Checked "moon clean" { & $ResolvedMoon clean --target-dir $TargetDir }
  Invoke-Checked "moon fmt --check" { & $ResolvedMoon fmt --check --target-dir $TargetDir }

  foreach ($target in @("wasm-gc", "js", "native")) {
    Invoke-Checked "moon check --target $target" {
      & $ResolvedMoon check --target $target --target-dir $TargetDir
    }
    Invoke-Checked "moon test --target $target" {
      & $ResolvedMoon test --target $target --target-dir $TargetDir
    }
  }

  Invoke-Checked "CLI parse smoke test" {
    $Output = & $ResolvedMoon run --target wasm-gc --target-dir $TargetDir cmd/range-tool `
      parse --range "bytes=0-499,-100"
    $Output | Write-Host
    if ($LASTEXITCODE -ne 0 -or $Output -notmatch '"ok":true') {
      throw "CLI parse smoke test returned an unsuccessful result"
    }
  }
  Invoke-Checked "CLI resolve smoke test" {
    $Output = & $ResolvedMoon run --target js --target-dir $TargetDir cmd/range-tool `
      resolve --range "bytes=0-499,-100" --length "1000"
    $Output | Write-Host
    if ($LASTEXITCODE -ne 0 -or $Output -notmatch '"ok":true') {
      throw "CLI resolve smoke test returned an unsuccessful result"
    }
  }
  Invoke-Checked "CLI plan smoke test" {
    $Output = & $ResolvedMoon run --target native --target-dir $TargetDir cmd/range-tool `
      plan --range "bytes=0-99,900-" --length "1000"
    $Output | Write-Host
    if ($LASTEXITCODE -ne 0 -or $Output -notmatch '"ok":true') {
      throw "CLI plan smoke test returned an unsuccessful result"
    }
  }

  foreach ($example in @("parse", "resolve", "content_range", "response_plan")) {
    Invoke-Checked "example: $example" {
      & $ResolvedMoon run --target wasm-gc --target-dir $TargetDir "examples/$example"
    }
  }

  $PythonCommand = Get-Command python -ErrorAction SilentlyContinue
  if (-not $PythonCommand) {
    throw "Python 3 is required for scripts/count_code.py"
  }
  Invoke-Checked "code statistics" { & $PythonCommand.Source scripts/count_code.py }
  Invoke-Checked "moon package --list" {
    & $ResolvedMoon package --list --target-dir $TargetDir
  }

  Write-Host "ALL CHECKS PASSED"
} catch {
  Write-Error $_
  exit 1
} finally {
  Pop-Location
}
