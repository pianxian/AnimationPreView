param(
    [string]$InstallRoot = "$PSScriptRoot\\..\\build\\Release",
    [string]$PreviewHandlerDll = "$PSScriptRoot\\..\\build\\Release\\BandianPreviewHandler.dll",
    [switch]$Unregister
)

$progId = "Bandian.PreviewHandler"
$previewHandlerClsid = "{00000000-0000-0000-0000-000000000001}"
$previewHandlersCatalog = "HKLM:\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\PreviewHandlers"
$previewHandlerShellEx = "{8895B1C6-B41F-4C1C-A562-0D564250836F}"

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

function Set-RegistryValue {
    param(
        [string]$Path,
        [string]$Name,
        [string]$Value
    )

    if (-not (Test-Path $Path)) {
        New-Item -Path $Path -Force | Out-Null
    }

    if ($Name -eq "") {
        New-ItemProperty -Path $Path -Name "(default)" -Value $Value -Force | Out-Null
        Set-Item -Path $Path -Value $Value
    } else {
        New-ItemProperty -Path $Path -Name $Name -Value $Value -Force | Out-Null
    }
}

function Remove-RegistryTreeIfExists {
    param([string]$Path)

    if (Test-Path $Path) {
        Remove-Item -Path $Path -Recurse -Force
    }
}

Assert-Admin

Write-Step "Install root: $InstallRoot"
Write-Step "Preview handler DLL: $PreviewHandlerDll"
Write-Step "Preview handler CLSID: $previewHandlerClsid"

if ($Unregister) {
    Write-Step "Removing Preview Handler registration."
    Remove-RegistryTreeIfExists "Registry::HKEY_CLASSES_ROOT\\$progId"
    Remove-RegistryTreeIfExists "Registry::HKEY_CLASSES_ROOT\\CLSID\\$previewHandlerClsid"
    Remove-ItemProperty -Path $previewHandlersCatalog -Name $previewHandlerClsid -ErrorAction SilentlyContinue
    Write-Step "Unregister complete."
    exit 0
}

if (-not (Test-Path $PreviewHandlerDll)) {
    throw "Preview handler DLL not found at: $PreviewHandlerDll"
}

Write-Step "Writing HKCR extension bindings."
Set-RegistryValue -Path "Registry::HKEY_CLASSES_ROOT\\.svga" -Name "" -Value $progId
Set-RegistryValue -Path "Registry::HKEY_CLASSES_ROOT\\.pag" -Name "" -Value $progId

Write-Step "Writing ProgID shell extension bindings."
Set-RegistryValue -Path "Registry::HKEY_CLASSES_ROOT\\$progId" -Name "" -Value "Bandian Preview Handler"
Set-RegistryValue -Path "Registry::HKEY_CLASSES_ROOT\\$progId\\ShellEx\\$previewHandlerShellEx" -Name "" -Value $previewHandlerClsid

Write-Step "Writing CLSID registration."
Set-RegistryValue -Path "Registry::HKEY_CLASSES_ROOT\\CLSID\\$previewHandlerClsid" -Name "" -Value "Bandian Preview Handler"
Set-RegistryValue -Path "Registry::HKEY_CLASSES_ROOT\\CLSID\\$previewHandlerClsid\\InprocServer32" -Name "" -Value $PreviewHandlerDll
Set-RegistryValue -Path "Registry::HKEY_CLASSES_ROOT\\CLSID\\$previewHandlerClsid\\InprocServer32" -Name "ThreadingModel" -Value "Apartment"

Write-Step "Writing PreviewHandlers catalog entry."
Set-RegistryValue -Path $previewHandlersCatalog -Name $previewHandlerClsid -Value "Bandian Preview Handler"

Write-Step "Registration script completed."
Write-Step "Note: the native DLL still needs real COM exports and Preview Handler interfaces before Explorer can load it successfully."
Write-Step "Verification: open Explorer, enable Preview Pane, then select a .svga or .pag file."
