param(
    [string]$InstallRoot = "$PSScriptRoot\\..\\build\\Release",
    [string]$PreviewHandlerDll = "$PSScriptRoot\\..\\build\\Release\\BandianPreviewHandler.dll",
    [string]$WebRoot = "$PSScriptRoot\\..\\build\\Release\\web",
    [string]$WebView2LoaderDll = "$PSScriptRoot\\..\\build\\Release\\WebView2Loader.dll",
    [string]$Configuration = "Release",
    [string]$Generator = "Visual Studio 17 2022",
    [string]$Platform = "x64",
    [switch]$InstallDependencies,
    [switch]$BuildFromSource,
    [switch]$Unregister,
    [switch]$WhatIf
)

$ErrorActionPreference = "Stop"

$progId = "Bandian.PreviewHandler"
$previewHandlerClsid = "{D5875B64-6C54-4841-A5F8-CF5A68320019}"
$previewHandlerHostAppId = "{6D2B5079-2F0B-48DD-AB7F-97CEC514D30B}"
$legacyPreviewHandlerAppIds = @(
    "{8698868E-123B-4763-B9DE-3C217FCBCC37}"
)
$previewHandlerName = "Bandian Preview Handler"
$classesRoot = "Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Classes"
$previewHandlersCatalog = "Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\PreviewHandlers"
$previewHandlerShellEx = "{8895B1C6-B41F-4C1C-A562-0D564250836F}"
$supportedExtensions = @(".svga", ".pag", ".mp4")

function Write-Step {
    param([string]$Message)
    Write-Host "[BandianPreviewHandler] $Message"
}

function Assert-Admin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw "Please run this script as Administrator."
    }
}

function Invoke-Download {
    param(
        [string]$Url,
        [string]$Destination
    )

    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Invoke-WebRequest -Uri $Url -OutFile $Destination
}

function Invoke-Action {
    param(
        [string]$Description,
        [scriptblock]$Action
    )

    if ($WhatIf) {
        Write-Step "WhatIf: $Description"
        return
    }

    & $Action
}

function Get-VSWherePath {
    $vsWherePath = Join-Path ${env:ProgramFiles(x86)} "Microsoft Visual Studio\\Installer\\vswhere.exe"
    if (Test-Path $vsWherePath) {
        return $vsWherePath
    }

    return $null
}

function Get-BuildToolsInstallPath {
    $vsWherePath = Get-VSWherePath
    if (-not $vsWherePath) {
        return $null
    }

    $installPath = & $vsWherePath `
        -latest `
        -products * `
        -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 `
        -property installationPath 2>$null

    if ([string]::IsNullOrWhiteSpace($installPath)) {
        return $null
    }

    return $installPath.Trim()
}

function Get-LatestVisualStudioInstallerLogs {
    $tempDirectory = [System.IO.Path]::GetTempPath()
    if (-not (Test-Path $tempDirectory)) {
        return @()
    }

    return Get-ChildItem -Path $tempDirectory -Filter "dd_*" -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 8
}

function Format-VisualStudioLogHint {
    $logs = Get-LatestVisualStudioInstallerLogs
    if (-not $logs -or $logs.Count -eq 0) {
        return "No Visual Studio setup logs were found under %TEMP%."
    }

    $logLines = $logs | ForEach-Object {
        $_.FullName
    }

    return "Latest Visual Studio setup logs:`n" + ($logLines -join "`n")
}

function Ensure-WebView2Sdk {
    param(
        [string]$SourceRoot
    )

    $sdkRoot = Join-Path $SourceRoot ".local\\WebView2Sdk"
    $includePath = Join-Path $sdkRoot "include\\WebView2.h"
    $loaderLibPath = Join-Path $sdkRoot "lib\\x64\\WebView2Loader.dll.lib"
    $loaderDllPath = Join-Path $sdkRoot "bin\\x64\\WebView2Loader.dll"

    if ((Test-Path $includePath) -and (Test-Path $loaderLibPath) -and (Test-Path $loaderDllPath)) {
        Write-Step "WebView2 SDK already available at: $sdkRoot"
        $env:BANDIAN_WEBVIEW2_SDK_ROOT = $sdkRoot
        return $sdkRoot
    }

    $packageUrl = "https://api.nuget.org/v3-flatcontainer/microsoft.web.webview2/1.0.4015-prerelease/microsoft.web.webview2.1.0.4015-prerelease.nupkg"
    $packagePath = Join-Path $env:TEMP "microsoft.web.webview2.1.0.4015-prerelease.nupkg"
    $extractRoot = Join-Path $sdkRoot "_package"

    Write-Step "Downloading vendored WebView2 SDK package..."
    if (-not $WhatIf) {
        Invoke-Download -Url $packageUrl -Destination $packagePath

        if (Test-Path $sdkRoot) {
            Remove-Item -Path $sdkRoot -Recurse -Force
        }

        New-Item -ItemType Directory -Path (Join-Path $sdkRoot "include") -Force | Out-Null
        New-Item -ItemType Directory -Path (Join-Path $sdkRoot "lib\\x64") -Force | Out-Null
        New-Item -ItemType Directory -Path (Join-Path $sdkRoot "bin\\x64") -Force | Out-Null

        Add-Type -AssemblyName System.IO.Compression.FileSystem
        [System.IO.Compression.ZipFile]::ExtractToDirectory($packagePath, $extractRoot)

        Copy-Item -Path (Join-Path $extractRoot "build\\native\\include\\WebView2.h") -Destination $includePath -Force
        Copy-Item -Path (Join-Path $extractRoot "build\\native\\include\\WebView2EnvironmentOptions.h") -Destination (Join-Path $sdkRoot "include\\WebView2EnvironmentOptions.h") -Force
        Copy-Item -Path (Join-Path $extractRoot "build\\native\\x64\\WebView2Loader.dll.lib") -Destination $loaderLibPath -Force
        Copy-Item -Path (Join-Path $extractRoot "build\\native\\x64\\WebView2Loader.dll") -Destination $loaderDllPath -Force

        Remove-Item -Path $extractRoot -Recurse -Force
    } else {
        Write-Step "WhatIf: download and expand WebView2 SDK into $sdkRoot"
    }

    $env:BANDIAN_WEBVIEW2_SDK_ROOT = $sdkRoot
    Write-Step "WebView2 SDK prepared at: $sdkRoot"
    return $sdkRoot
}

function Resolve-CMakePath {
    $cmakeCommand = Get-Command cmake.exe -ErrorAction SilentlyContinue
    if ($cmakeCommand) {
        return $cmakeCommand.Source
    }

    $buildToolsInstallPath = Get-BuildToolsInstallPath
    if ($buildToolsInstallPath) {
        # Fall back to the CMake binary that ships with Visual Studio Build Tools.
        $bundledCMake = Join-Path $buildToolsInstallPath "Common7\\IDE\\CommonExtensions\\Microsoft\\CMake\\CMake\\bin\\cmake.exe"
        if (Test-Path $bundledCMake) {
            return $bundledCMake
        }
    }

    return $null
}

function Test-WebView2RuntimeInstalled {
    $runtimeClientId = "{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}"
    $candidateKeys = @(
        "Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\EdgeUpdate\Clients\$runtimeClientId",
        "Registry::HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\$runtimeClientId",
        "Registry::HKEY_CURRENT_USER\SOFTWARE\Microsoft\EdgeUpdate\Clients\$runtimeClientId"
    )

    foreach ($candidateKey in $candidateKeys) {
        if (Test-Path $candidateKey) {
            $client = Get-ItemProperty -Path $candidateKey -ErrorAction SilentlyContinue
            if ($client -and -not [string]::IsNullOrWhiteSpace($client.pv)) {
                return $true
            }
        }
    }

    return $false
}

function Ensure-VisualStudioBuildTools {
    $existingInstallPath = Get-BuildToolsInstallPath
    if ($existingInstallPath) {
        Write-Step "Visual Studio Build Tools already available at: $existingInstallPath"
        return
    }

    # Use the official Microsoft bootstrapper so the script stays self-contained on a fresh VM.
    $bootstrapperUrl = "https://aka.ms/vs/17/release/vs_BuildTools.exe"
    $bootstrapperPath = Join-Path $env:TEMP "vs_BuildTools.exe"
    $targetInstallPath = Join-Path ${env:ProgramFiles(x86)} "Microsoft Visual Studio\\2022\\BuildTools"

    Write-Step "Downloading Visual Studio Build Tools bootstrapper..."
    if (-not $WhatIf) {
        Invoke-Download -Url $bootstrapperUrl -Destination $bootstrapperPath
    } else {
        Write-Step "WhatIf: download $bootstrapperUrl"
    }

    $arguments = @(
        "--passive",
        "--wait",
        "--norestart",
        "--nocache",
        "--installPath", "`"$targetInstallPath`"",
        "--add", "Microsoft.VisualStudio.Workload.VCTools",
        "--includeRecommended"
    )

    Write-Step "Installing Visual Studio Build Tools with C++ workload..."
    Write-Step "If the installer shows a Microsoft dialog, let it finish instead of closing it manually."
    if (-not $WhatIf) {
        $installer = Start-Process -FilePath $bootstrapperPath -ArgumentList $arguments -Wait -PassThru
        if ($installer.ExitCode -notin @(0, 3010)) {
            $logHint = Format-VisualStudioLogHint
            throw "Visual Studio Build Tools installation failed with exit code $($installer.ExitCode).`n$logHint"
        }
        if ($installer.ExitCode -eq 3010) {
            Write-Step "Visual Studio Build Tools requested a restart. The build may still work without restarting, but reboot is recommended."
        }
    } else {
        Write-Step "WhatIf: install Visual Studio Build Tools"
    }
}

function Ensure-WebView2Runtime {
    if (Test-WebView2RuntimeInstalled) {
        Write-Step "WebView2 Runtime is already installed."
        return
    }

    $runtimeUrl = "https://go.microsoft.com/fwlink/p/?LinkId=2124703"
    $runtimeInstallerPath = Join-Path $env:TEMP "MicrosoftEdgeWebView2Setup.exe"

    Write-Step "Downloading Evergreen WebView2 Runtime bootstrapper..."
    if (-not $WhatIf) {
        Invoke-Download -Url $runtimeUrl -Destination $runtimeInstallerPath
    } else {
        Write-Step "WhatIf: download $runtimeUrl"
    }

    Write-Step "Installing Evergreen WebView2 Runtime..."
    if (-not $WhatIf) {
        $installer = Start-Process -FilePath $runtimeInstallerPath -ArgumentList "/silent", "/install" -Wait -PassThru
        if ($installer.ExitCode -notin @(0, 2147747880)) {
            throw "WebView2 Runtime installation failed with exit code $($installer.ExitCode)."
        }
    } else {
        Write-Step "WhatIf: install Evergreen WebView2 Runtime"
    }
}

function Ensure-BuildDependencies {
    Ensure-VisualStudioBuildTools
    Ensure-WebView2Runtime

    $cmakePath = Resolve-CMakePath
    if (-not $cmakePath) {
        throw "CMake was not found after dependency installation. Please reopen PowerShell or install CMake manually."
    }

    Write-Step "CMake resolved to: $cmakePath"
}

function Invoke-PreviewHandlerBuild {
    param(
        [string]$SourceRoot,
        [string]$BuildRoot
    )

    $cmakePath = Resolve-CMakePath
    if (-not $cmakePath) {
        throw "CMake is required to build BandianPreviewHandler.dll. Use -InstallDependencies first."
    }

    $webView2SdkRoot = Ensure-WebView2Sdk -SourceRoot $SourceRoot

    # Build from the checked-out source tree so registration can be one-shot on a clean machine.
    Write-Step "Configuring Windows Preview Handler build..."
    if (-not $WhatIf) {
        & $cmakePath -S $SourceRoot -B $BuildRoot -G $Generator -A $Platform
        if ($LASTEXITCODE -ne 0) {
            throw "CMake configure failed with exit code $LASTEXITCODE."
        }
    } else {
        Write-Step "WhatIf: `"$cmakePath`" -S `"$SourceRoot`" -B `"$BuildRoot`" -G `"$Generator`" -A $Platform"
    }

    Write-Step "Building Windows Preview Handler..."
    if (-not $WhatIf) {
        & $cmakePath --build $BuildRoot --config $Configuration
        if ($LASTEXITCODE -ne 0) {
            throw "CMake build failed with exit code $LASTEXITCODE."
        }
    } else {
        Write-Step "WhatIf: `"$cmakePath`" --build `"$BuildRoot`" --config $Configuration"
    }
}

function Set-RegistryValue {
    param(
        [string]$Path,
        [string]$Name,
        [string]$Value
    )

    Invoke-Action -Description "Set registry value '$Path' name '$Name' to '$Value'" -Action {
        $nativePath = Convert-ToNativeRegistryPath -Path $Path
        $arguments = @("add", $nativePath, "/ve", "/t", "REG_SZ", "/d", $Value, "/f")
        if (-not [string]::IsNullOrEmpty($Name)) {
            $arguments = @("add", $nativePath, "/v", $Name, "/t", "REG_SZ", "/d", $Value, "/f")
        }

        $regOutput = & reg.exe @arguments 2>&1
        if ($LASTEXITCODE -ne 0) {
            $detail = ($regOutput | Out-String).Trim()
            if ([string]::IsNullOrWhiteSpace($detail)) {
                $detail = "No additional reg.exe output was captured."
            }
            throw "reg.exe failed while writing '$nativePath'.`n$detail"
        }
    }
}

function Set-RegistryDwordValue {
    param(
        [string]$Path,
        [string]$Name,
        [uint32]$Value
    )

    Invoke-Action -Description "Set registry DWORD '$Path' name '$Name' to '$Value'" -Action {
        $nativePath = Convert-ToNativeRegistryPath -Path $Path
        $regOutput = & reg.exe add $nativePath /v $Name /t REG_DWORD /d $Value /f 2>&1
        if ($LASTEXITCODE -ne 0) {
            $detail = ($regOutput | Out-String).Trim()
            if ([string]::IsNullOrWhiteSpace($detail)) {
                $detail = "No additional reg.exe output was captured."
            }
            throw "reg.exe failed while writing DWORD '$nativePath'.`n$detail"
        }
    }
}

function Convert-ToNativeRegistryPath {
    param(
        [string]$Path
    )

    $normalizedPath = $Path -replace '^Registry::', ''
    $nativeRootMap = @{
        'HKEY_CLASSES_ROOT'   = 'HKCR'
        'HKEY_CURRENT_USER'   = 'HKCU'
        'HKEY_LOCAL_MACHINE'  = 'HKLM'
        'HKEY_USERS'          = 'HKU'
        'HKEY_CURRENT_CONFIG' = 'HKCC'
    }

    foreach ($rootName in $nativeRootMap.Keys) {
        if ($normalizedPath.StartsWith("$rootName\")) {
            return $normalizedPath -replace "^$rootName", $nativeRootMap[$rootName]
        }
    }

    throw "Registry path is invalid: $Path"
}

function Remove-RegistryTreeIfExists {
    param([string]$Path)

    Invoke-Action -Description "Remove registry tree '$Path'" -Action {
        if (-not (Test-Path $Path)) {
            return
        }

        $nativePath = Convert-ToNativeRegistryPath -Path $Path
        $regOutput = & reg.exe delete $nativePath /f 2>&1
        if ($LASTEXITCODE -gt 1) {
            $detail = ($regOutput | Out-String).Trim()
            throw "reg.exe failed while deleting '$nativePath'.`n$detail"
        }
    }
}

function Remove-RegistryValueIfExists {
    param(
        [string]$Path,
        [string]$Name
    )

    Invoke-Action -Description "Remove registry value '$Name' from '$Path'" -Action {
        if (-not (Test-Path $Path)) {
            return
        }

        $existingValue = Get-ItemProperty -Path $Path -Name $Name -ErrorAction SilentlyContinue
        if ($null -eq $existingValue) {
            return
        }

        $nativePath = Convert-ToNativeRegistryPath -Path $Path
        $regOutput = & reg.exe delete $nativePath /v $Name /f 2>&1
        if ($LASTEXITCODE -gt 1) {
            $detail = ($regOutput | Out-String).Trim()
            throw "reg.exe failed while deleting value '$Name' from '$nativePath'.`n$detail"
        }
    }
}

Assert-Admin

$resolvedInstallRoot = [System.IO.Path]::GetFullPath($InstallRoot)
$resolvedPreviewHandlerDll = [System.IO.Path]::GetFullPath($PreviewHandlerDll)
$resolvedWebRoot = [System.IO.Path]::GetFullPath($WebRoot)
$resolvedWebView2LoaderDll = [System.IO.Path]::GetFullPath($WebView2LoaderDll)
$sourceRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot ".."))
$buildRoot = [System.IO.Path]::GetFullPath((Join-Path $sourceRoot "build"))

Write-Step "Install root: $resolvedInstallRoot"
Write-Step "Preview handler DLL: $resolvedPreviewHandlerDll"
Write-Step "Renderer web root: $resolvedWebRoot"
Write-Step "WebView2 loader DLL: $resolvedWebView2LoaderDll"
Write-Step "Build source root: $sourceRoot"
Write-Step "Build root: $buildRoot"
Write-Step "Preview handler CLSID: $previewHandlerClsid"
Write-Step "Preview handler host AppID: $previewHandlerHostAppId"
Write-Step "Supported extensions: $($supportedExtensions -join ', ')"

if ($Unregister) {
    Write-Step "Removing Preview Handler registration for $($supportedExtensions -join ', ')."

    foreach ($extension in $supportedExtensions) {
        Remove-RegistryTreeIfExists -Path "$classesRoot\$extension\ShellEx\$previewHandlerShellEx"
    }

    Remove-RegistryTreeIfExists -Path "$classesRoot\$progId"
    Remove-RegistryTreeIfExists -Path "$classesRoot\CLSID\$previewHandlerClsid"
    Remove-RegistryValueIfExists -Path $previewHandlersCatalog -Name $previewHandlerClsid

    foreach ($legacyAppId in $legacyPreviewHandlerAppIds) {
        Remove-RegistryTreeIfExists -Path "$classesRoot\AppID\$legacyAppId"
    }

    Write-Step "Unregister complete."
    Write-Step "Explorer or prevhost.exe may need a restart before the Preview Pane reflects removal."
    exit 0
}

if ($InstallDependencies) {
    Ensure-BuildDependencies
}

if ($BuildFromSource) {
    Invoke-PreviewHandlerBuild -SourceRoot $sourceRoot -BuildRoot $buildRoot
}

if (-not (Test-Path $resolvedPreviewHandlerDll)) {
    throw "Preview handler DLL not found at: $resolvedPreviewHandlerDll"
}

if (-not (Test-Path $resolvedWebRoot)) {
    throw "Renderer web root not found at: $resolvedWebRoot"
}

if (-not (Test-Path (Join-Path $resolvedWebRoot "svga-preview.html"))) {
    throw "SVGA preview page not found under: $resolvedWebRoot"
}

if (-not (Test-Path (Join-Path $resolvedWebRoot "pag-preview.html"))) {
    throw "PAG preview page not found under: $resolvedWebRoot"
}

if (-not (Test-Path (Join-Path $resolvedWebRoot "vap-preview.html"))) {
    throw "VAP preview page not found under: $resolvedWebRoot"
}

if (-not (Test-Path (Join-Path $resolvedWebRoot "vap-config-parser.js"))) {
    throw "VAP MP4 config parser not found under: $resolvedWebRoot"
}

if (-not (Test-Path (Join-Path $resolvedWebRoot "vendor\vap.min.js"))) {
    throw "Tencent VAP Web runtime not found under: $resolvedWebRoot\vendor"
}

if (-not (Test-Path $resolvedWebView2LoaderDll)) {
    if ($BuildFromSource -and -not [string]::IsNullOrWhiteSpace($env:BANDIAN_WEBVIEW2_SDK_ROOT)) {
        $resolvedWebView2LoaderDll = Join-Path $env:BANDIAN_WEBVIEW2_SDK_ROOT "bin\\x64\\WebView2Loader.dll"
    }
}

if (-not (Test-Path $resolvedWebView2LoaderDll)) {
    throw "WebView2Loader.dll not found at: $resolvedWebView2LoaderDll"
}

Write-Step "Writing extension Preview Handler shell bindings without replacing default file associations."
foreach ($extension in $supportedExtensions) {
    Set-RegistryValue -Path "$classesRoot\$extension\ShellEx\$previewHandlerShellEx" -Name "" -Value $previewHandlerClsid
}

Write-Step "Writing optional ProgID shell extension bindings."
Set-RegistryValue -Path "$classesRoot\$progId" -Name "" -Value $previewHandlerName
Set-RegistryValue -Path "$classesRoot\$progId\ShellEx\$previewHandlerShellEx" -Name "" -Value $previewHandlerClsid

Write-Step "Writing CLSID registration."
Set-RegistryValue -Path "$classesRoot\CLSID\$previewHandlerClsid" -Name "" -Value $previewHandlerName
# Preview handlers are normally hosted by the system prevhost surrogate, not a custom AppID.
Set-RegistryValue -Path "$classesRoot\CLSID\$previewHandlerClsid" -Name "AppID" -Value $previewHandlerHostAppId
Set-RegistryDwordValue -Path "$classesRoot\CLSID\$previewHandlerClsid" -Name "DisableLowILProcessIsolation" -Value 1
Set-RegistryValue -Path "$classesRoot\CLSID\$previewHandlerClsid\InprocServer32" -Name "" -Value $resolvedPreviewHandlerDll
Set-RegistryValue -Path "$classesRoot\CLSID\$previewHandlerClsid\InprocServer32" -Name "ThreadingModel" -Value "Apartment"
Set-RegistryValue -Path "$classesRoot\CLSID\$previewHandlerClsid\InprocServer32" -Name "ProgID" -Value $progId

Write-Step "Removing legacy custom AppID registrations if they exist."
foreach ($legacyAppId in $legacyPreviewHandlerAppIds) {
    Remove-RegistryTreeIfExists -Path "$classesRoot\AppID\$legacyAppId"
}

Write-Step "Writing PreviewHandlers catalog entry."
Set-RegistryValue -Path $previewHandlersCatalog -Name $previewHandlerClsid -Value $previewHandlerName

Write-Step "Registration script completed."
Write-Step "Runtime payload looks complete: DLL + WebView2Loader + web assets."
Write-Step "Verification on Windows: enable Explorer Preview Pane, then select .svga, .pag, and Tencent VAP .mp4 files."
Write-Step "If Explorer shows a blank preview, install the Evergreen WebView2 Runtime from https://developer.microsoft.com/microsoft-edge/webview2/ and restart Explorer."
