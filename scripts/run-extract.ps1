[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Path,

    [ValidateSet("technical", "text")]
    [string]$Mode = "text",

    [string]$WorkDir,

    [ValidateSet("ask", "yes", "no")]
    [string]$InstallMissing = "no",

    [string]$Python = "py"
)

$ErrorActionPreference = "Stop"

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot = Split-Path -Parent $scriptRoot
$extractScript = Join-Path $scriptRoot "extract.py"
$vendorDir = Join-Path $repoRoot ".vendor"

if (-not (Test-Path -LiteralPath $extractScript)) {
    throw "Could not find extract.py at $extractScript"
}

if (-not (Test-Path -LiteralPath $Path)) {
    throw "Document not found: $Path"
}

if ($WorkDir) {
    $env:BOOK_SKILL_WORKDIR = $WorkDir
}

$env:BOOK_SKILL_VENDOR_DIR = $vendorDir

if ($Python -eq "py") {
    & py -3.12 $extractScript $Path --mode $Mode --install-missing $InstallMissing
    if ($LASTEXITCODE -ne 0) {
        exit $LASTEXITCODE
    }
} else {
    & $Python $extractScript $Path --mode $Mode --install-missing $InstallMissing
    if ($LASTEXITCODE -ne 0) {
        exit $LASTEXITCODE
    }
}
