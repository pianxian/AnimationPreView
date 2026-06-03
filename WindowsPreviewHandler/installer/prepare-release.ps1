param(
    [string]$SourceDll = "$PSScriptRoot\\..\\build\\Release\\BandianPreviewHandler.dll",
    [string]$OutputRoot = "$PSScriptRoot\\..\\dist\\package"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Write-Step {
    param([string]$Message)
    Write-Host "[BandianPreviewHandler] $Message"
}

$resolvedOutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
$resolvedSourceDll = [System.IO.Path]::GetFullPath($SourceDll)
$resolvedInstallerScript = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "register-preview-handler.ps1"))
$resolvedReleaseChecklist = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "..\\docs\\release-checklist.md"))

Write-Step "Preparing placeholder release package."
Write-Step "Output root: $resolvedOutputRoot"

New-Item -ItemType Directory -Path $resolvedOutputRoot -Force | Out-Null

if (Test-Path $resolvedSourceDll) {
    Copy-Item -Path $resolvedSourceDll -Destination (Join-Path $resolvedOutputRoot "BandianPreviewHandler.dll") -Force
    Write-Step "Copied DLL into package."
} else {
    # Keep the packaging script honest: on macOS we expect this to be missing.
    Write-Step "Source DLL not found. Leaving package without a binary placeholder."
}

Copy-Item -Path $resolvedInstallerScript -Destination (Join-Path $resolvedOutputRoot "install-or-uninstall.ps1") -Force
Copy-Item -Path $resolvedReleaseChecklist -Destination (Join-Path $resolvedOutputRoot "release-checklist.md") -Force

Write-Step "Package preparation complete."
Write-Step "This script does not validate Explorer integration; it only stages the expected release layout."
