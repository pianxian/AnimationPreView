param(
    [string]$SourceDll = "$PSScriptRoot\\..\\build\\Release\\BandianPreviewHandler.dll",
    [string]$OutputRoot = "$PSScriptRoot\\..\\dist\\package",
    [string]$SourceWebRoot = "$PSScriptRoot\\..\\web",
    [string]$SourceWebView2LoaderDll = "$PSScriptRoot\\..\\..\\Vendor\\WebView2Sdk\\bin\\x64\\WebView2Loader.dll"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Write-Step {
    param([string]$Message)
    Write-Host "[BandianPreviewHandler] $Message"
}

$resolvedOutputRoot = [System.IO.Path]::GetFullPath($OutputRoot)
$resolvedSourceDll = [System.IO.Path]::GetFullPath($SourceDll)
$resolvedSourceWebRoot = [System.IO.Path]::GetFullPath($SourceWebRoot)
$resolvedSourceWebView2LoaderDll = [System.IO.Path]::GetFullPath($SourceWebView2LoaderDll)
$resolvedInstallerScript = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "register-preview-handler.ps1"))
$resolvedInstallLauncher = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "..\\install-preview-handler.cmd"))
$resolvedUninstallLauncher = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "..\\uninstall-preview-handler.cmd"))
$resolvedCMakeLists = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "..\\CMakeLists.txt"))
$resolvedSourceRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "..\\src"))
$resolvedReleaseChecklist = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "..\\docs\\release-checklist.md"))
$resolvedRegistrationDoc = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "..\\docs\\registration.md"))
$resolvedReadme = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "..\\README.md"))
$resolvedThirdPartyNotices = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "..\\..\\ThirdPartyNotices.md"))
$resolvedLicenseRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot "..\\..\\Licenses"))

Write-Step "Preparing Windows Preview Handler release package."
Write-Step "Output root: $resolvedOutputRoot"

if (Test-Path $resolvedOutputRoot) {
    Remove-Item -Path $resolvedOutputRoot -Recurse -Force
}

New-Item -ItemType Directory -Path $resolvedOutputRoot -Force | Out-Null

if (Test-Path $resolvedSourceDll) {
    Copy-Item -Path $resolvedSourceDll -Destination (Join-Path $resolvedOutputRoot "BandianPreviewHandler.dll") -Force
    Write-Step "Copied DLL into package."
} else {
    # Keep the packaging script honest: on macOS we expect this to be missing.
    Write-Step "Source DLL not found. Leaving package without a binary placeholder."
}

if (Test-Path $resolvedSourceWebRoot) {
    Copy-Item -Path $resolvedSourceWebRoot -Destination (Join-Path $resolvedOutputRoot "web") -Recurse -Force
    Write-Step "Copied web renderer assets into package."
} else {
    Write-Step "Web renderer assets not found. Package will be incomplete."
}

if (Test-Path $resolvedSourceWebView2LoaderDll) {
    Copy-Item -Path $resolvedSourceWebView2LoaderDll -Destination (Join-Path $resolvedOutputRoot "WebView2Loader.dll") -Force
    Write-Step "Copied WebView2 loader DLL into package."
} else {
    Write-Step "WebView2 loader DLL not found. Package will require a manual copy."
}

Copy-Item -Path $resolvedCMakeLists -Destination (Join-Path $resolvedOutputRoot "CMakeLists.txt") -Force
Copy-Item -Path $resolvedSourceRoot -Destination (Join-Path $resolvedOutputRoot "src") -Recurse -Force
Copy-Item -Path $resolvedInstallerScript -Destination (Join-Path $resolvedOutputRoot "install-or-uninstall.ps1") -Force
Copy-Item -Path $resolvedInstallLauncher -Destination (Join-Path $resolvedOutputRoot "install-preview-handler.cmd") -Force
Copy-Item -Path $resolvedUninstallLauncher -Destination (Join-Path $resolvedOutputRoot "uninstall-preview-handler.cmd") -Force
Copy-Item -Path $resolvedReleaseChecklist -Destination (Join-Path $resolvedOutputRoot "release-checklist.md") -Force
Copy-Item -Path $resolvedRegistrationDoc -Destination (Join-Path $resolvedOutputRoot "registration.md") -Force
Copy-Item -Path $resolvedReadme -Destination (Join-Path $resolvedOutputRoot "README.md") -Force
Copy-Item -Path $resolvedThirdPartyNotices -Destination (Join-Path $resolvedOutputRoot "ThirdPartyNotices.md") -Force
Copy-Item -Path (Join-Path $resolvedLicenseRoot "*.txt") -Destination $resolvedOutputRoot -Force

Write-Step "Package preparation complete."
Write-Step "This script stages the installable payload with source files included for one-click builds on a clean Windows machine."
