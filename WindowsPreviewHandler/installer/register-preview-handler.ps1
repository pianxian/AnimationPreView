param(
    [string]$InstallRoot = "$PSScriptRoot\\..\\build\\Release",
    [string]$PreviewHandlerDll = "$PSScriptRoot\\..\\build\\Release\\BandianPreviewHandler.dll",
    [string]$WebRoot = "$PSScriptRoot\\..\\build\\Release\\web",
    [string]$WebView2LoaderDll = "$PSScriptRoot\\..\\build\\Release\\WebView2Loader.dll",
    [switch]$Unregister,
    [switch]$WhatIf
)

$progId = "Bandian.PreviewHandler"
$previewHandlerClsid = "{D5875B64-6C54-4841-A5F8-CF5A68320019}"
$previewHandlerAppId = "{8698868E-123B-4763-B9DE-3C217FCBCC37}"
$previewHandlerName = "Bandian Preview Handler"
$previewHandlersCatalog = "Registry::HKEY_LOCAL_MACHINE\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\PreviewHandlers"
$previewHandlerShellEx = "{8895B1C6-B41F-4C1C-A562-0D564250836F}"
$supportedExtensions = @(".svga", ".pag")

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

function Set-RegistryValue {
    param(
        [string]$Path,
        [string]$Name,
        [string]$Value
    )

    Invoke-Action -Description "Set registry value '$Path' name '$Name' to '$Value'" -Action {
        if (-not (Test-Path $Path)) {
            New-Item -Path $Path -Force | Out-Null
        }

        if ([string]::IsNullOrEmpty($Name)) {
            Set-Item -Path $Path -Value $Value
        } else {
            New-ItemProperty -Path $Path -Name $Name -Value $Value -PropertyType String -Force | Out-Null
        }
    }
}

function Remove-RegistryTreeIfExists {
    param([string]$Path)

    Invoke-Action -Description "Remove registry tree '$Path'" -Action {
        if (Test-Path $Path) {
            Remove-Item -Path $Path -Recurse -Force
        }
    }
}

function Remove-RegistryValueIfExists {
    param(
        [string]$Path,
        [string]$Name
    )

    Invoke-Action -Description "Remove registry value '$Name' from '$Path'" -Action {
        if (Test-Path $Path) {
            Remove-ItemProperty -Path $Path -Name $Name -ErrorAction SilentlyContinue
        }
    }
}

Assert-Admin

$resolvedInstallRoot = [System.IO.Path]::GetFullPath($InstallRoot)
$resolvedPreviewHandlerDll = [System.IO.Path]::GetFullPath($PreviewHandlerDll)
$resolvedWebRoot = [System.IO.Path]::GetFullPath($WebRoot)
$resolvedWebView2LoaderDll = [System.IO.Path]::GetFullPath($WebView2LoaderDll)

Write-Step "Install root: $resolvedInstallRoot"
Write-Step "Preview handler DLL: $resolvedPreviewHandlerDll"
Write-Step "Renderer web root: $resolvedWebRoot"
Write-Step "WebView2 loader DLL: $resolvedWebView2LoaderDll"
Write-Step "Preview handler CLSID: $previewHandlerClsid"
Write-Step "Preview handler AppID: $previewHandlerAppId"
Write-Step "Supported extensions: $($supportedExtensions -join ', ')"

if ($Unregister) {
    Write-Step "Removing Preview Handler registration for $($supportedExtensions -join ', ')."

    foreach ($extension in $supportedExtensions) {
        Remove-RegistryTreeIfExists -Path "Registry::HKEY_CLASSES_ROOT\\$extension\\ShellEx\\$previewHandlerShellEx"
    }

    Remove-RegistryTreeIfExists -Path "Registry::HKEY_CLASSES_ROOT\\$progId"
    Remove-RegistryTreeIfExists -Path "Registry::HKEY_CLASSES_ROOT\\CLSID\\$previewHandlerClsid"
    Remove-RegistryTreeIfExists -Path "Registry::HKEY_CLASSES_ROOT\\AppID\\$previewHandlerAppId"
    Remove-RegistryValueIfExists -Path $previewHandlersCatalog -Name $previewHandlerClsid

    Write-Step "Unregister complete."
    Write-Step "Explorer or prevhost.exe may need a restart before the Preview Pane reflects removal."
    exit 0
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

if (-not (Test-Path $resolvedWebView2LoaderDll)) {
    throw "WebView2Loader.dll not found at: $resolvedWebView2LoaderDll"
}

Write-Step "Writing extension Preview Handler shell bindings without replacing default file associations."
foreach ($extension in $supportedExtensions) {
    Set-RegistryValue -Path "Registry::HKEY_CLASSES_ROOT\\$extension\\ShellEx\\$previewHandlerShellEx" -Name "" -Value $previewHandlerClsid
}

Write-Step "Writing optional ProgID shell extension bindings."
Set-RegistryValue -Path "Registry::HKEY_CLASSES_ROOT\\$progId" -Name "" -Value $previewHandlerName
Set-RegistryValue -Path "Registry::HKEY_CLASSES_ROOT\\$progId\\ShellEx\\$previewHandlerShellEx" -Name "" -Value $previewHandlerClsid

Write-Step "Writing CLSID registration."
Set-RegistryValue -Path "Registry::HKEY_CLASSES_ROOT\\CLSID\\$previewHandlerClsid" -Name "" -Value $previewHandlerName
Set-RegistryValue -Path "Registry::HKEY_CLASSES_ROOT\\CLSID\\$previewHandlerClsid" -Name "AppID" -Value $previewHandlerAppId
Set-RegistryValue -Path "Registry::HKEY_CLASSES_ROOT\\CLSID\\$previewHandlerClsid\\InprocServer32" -Name "" -Value $resolvedPreviewHandlerDll
Set-RegistryValue -Path "Registry::HKEY_CLASSES_ROOT\\CLSID\\$previewHandlerClsid\\InprocServer32" -Name "ThreadingModel" -Value "Apartment"

Write-Step "Writing AppID registration."
Set-RegistryValue -Path "Registry::HKEY_CLASSES_ROOT\\AppID\\$previewHandlerAppId" -Name "" -Value $previewHandlerName

Write-Step "Writing PreviewHandlers catalog entry."
Set-RegistryValue -Path $previewHandlersCatalog -Name $previewHandlerClsid -Value $previewHandlerName

Write-Step "Registration script completed."
Write-Step "Runtime payload looks complete: DLL + WebView2Loader + web assets."
Write-Step "Verification on Windows: enable Explorer Preview Pane, then select a .svga file and a .pag file."
Write-Step "If Explorer shows a blank preview, install the Evergreen WebView2 Runtime from https://developer.microsoft.com/microsoft-edge/webview2/ and restart Explorer."
