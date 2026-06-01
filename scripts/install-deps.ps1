[CmdletBinding()]
param(
    [ValidateSet("pdf-text", "pdf-technical", "epub", "docx", "html", "rtf", "all")]
    [string]$For = "all",

    [string]$Python = "py"
)

$ErrorActionPreference = "Stop"

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot = Split-Path -Parent $scriptRoot
$vendorDir = Join-Path $repoRoot ".vendor"

$packageSets = @{
    "pdf-text"      = @("PyPDF2", "pdfminer.six")
    "pdf-technical" = @("docling")
    "epub"         = @("ebooklib", "beautifulsoup4")
    "docx"         = @("python-docx")
    "html"         = @("beautifulsoup4")
    "rtf"          = @("striprtf")
}

if ($For -eq "all") {
    $packages = $packageSets.Values | ForEach-Object { $_ } | Select-Object -Unique
} else {
    $packages = $packageSets[$For]
}

New-Item -ItemType Directory -Force -Path $vendorDir | Out-Null

if ($Python -eq "py") {
    & py -3.12 -m pip install @packages --target $vendorDir
    if ($LASTEXITCODE -ne 0) {
        exit $LASTEXITCODE
    }
} else {
    & $Python -m pip install @packages --target $vendorDir
    if ($LASTEXITCODE -ne 0) {
        exit $LASTEXITCODE
    }
}

Write-Host "Installed dependencies to $vendorDir"
