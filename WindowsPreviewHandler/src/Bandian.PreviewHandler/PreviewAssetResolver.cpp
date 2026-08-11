#include "PreviewAssetResolver.h"

#include "ComModule.h"
#include "Diagnostics.h"

#include <ShlObj.h>
#include <windows.h>

#include <filesystem>
#include <iterator>
#include <sstream>
#include <string_view>

namespace Bandian::PreviewHandler {
namespace {

std::wstring FormatMissingPathMessage(std::wstring_view label, const std::filesystem::path& path) {
    std::wstringstream stream;
    stream << label << L" missing: " << path.wstring();
    return stream.str();
}

HRESULT ResolveModuleDirectory(std::filesystem::path* moduleDirectory, std::wstring* errorMessage) {
    wchar_t modulePath[MAX_PATH]{};
    const DWORD moduleLength = GetModuleFileNameW(ModuleInstance(), modulePath, static_cast<DWORD>(std::size(modulePath)));
    if (moduleLength == 0 || moduleLength >= std::size(modulePath)) {
        if (errorMessage != nullptr) {
            *errorMessage = L"Unable to resolve the Preview Handler install directory.";
        }
        return HRESULT_FROM_WIN32(GetLastError());
    }

    *moduleDirectory = std::filesystem::path(modulePath).parent_path();
    return S_OK;
}

HRESULT ResolveLocalAppDataDirectory(std::filesystem::path* localAppDataDirectory, std::wstring* errorMessage) {
    PWSTR knownFolderPath = nullptr;
    const HRESULT result = SHGetKnownFolderPath(FOLDERID_LocalAppData, KF_FLAG_DEFAULT, nullptr, &knownFolderPath);
    if (FAILED(result)) {
        if (errorMessage != nullptr) {
            *errorMessage = L"Unable to resolve LocalAppData for WebView2 user data.";
        }
        return result;
    }

    *localAppDataDirectory = std::filesystem::path(knownFolderPath);
    CoTaskMemFree(knownFolderPath);
    return S_OK;
}

bool FileExists(const std::filesystem::path& path) {
    std::error_code errorCode;
    return std::filesystem::exists(path, errorCode) && !std::filesystem::is_directory(path, errorCode);
}

} // namespace

HRESULT PreviewAssetResolver::Resolve(
    const std::wstring& filePath,
    const std::wstring& formatKey,
    PreviewAssetPaths* paths,
    std::wstring* errorMessage
) {
    if (paths == nullptr) {
        return E_POINTER;
    }

    if (formatKey != L"svga" && formatKey != L"pag" && formatKey != L"vap") {
        if (errorMessage != nullptr) {
            *errorMessage = L"Only .svga, .pag, and Tencent VAP .mp4 previews are supported.";
        }
        return E_INVALIDARG;
    }

    std::filesystem::path moduleDirectory;
    HRESULT result = ResolveModuleDirectory(&moduleDirectory, errorMessage);
    if (FAILED(result)) {
        Diagnostics::LogHResult(L"ResolveModuleDirectory", result);
        return result;
    }

    const std::filesystem::path webRoot = moduleDirectory / L"web";
    const std::wstring previewPageName = formatKey == L"svga"
        ? L"svga-preview.html"
        : formatKey == L"pag" ? L"pag-preview.html" : L"vap-preview.html";
    const std::wstring runtimeName = formatKey == L"svga"
        ? L"svga.min.js"
        : formatKey == L"pag" ? L"libpag.min.js" : L"vap.min.js";
    const std::filesystem::path previewPagePath = webRoot / previewPageName;
    const std::filesystem::path bridgeScriptPath = webRoot / L"shared-bridge.js";
    const std::filesystem::path metricsStylePath = webRoot / L"shared-metrics.css";
    const std::filesystem::path runtimePath = webRoot / L"vendor" / runtimeName;

    if (!FileExists(previewPagePath)) {
        if (errorMessage != nullptr) {
            *errorMessage = FormatMissingPathMessage(L"Preview page", previewPagePath);
        }
        Diagnostics::Log(*errorMessage);
        return HRESULT_FROM_WIN32(ERROR_FILE_NOT_FOUND);
    }

    if (!FileExists(bridgeScriptPath)) {
        if (errorMessage != nullptr) {
            *errorMessage = FormatMissingPathMessage(L"Bridge script", bridgeScriptPath);
        }
        Diagnostics::Log(*errorMessage);
        return HRESULT_FROM_WIN32(ERROR_FILE_NOT_FOUND);
    }

    if (!FileExists(metricsStylePath)) {
        if (errorMessage != nullptr) {
            *errorMessage = FormatMissingPathMessage(L"Shared stylesheet", metricsStylePath);
        }
        Diagnostics::Log(*errorMessage);
        return HRESULT_FROM_WIN32(ERROR_FILE_NOT_FOUND);
    }

    if (!FileExists(runtimePath)) {
        if (errorMessage != nullptr) {
            *errorMessage = FormatMissingPathMessage(L"Renderer runtime", runtimePath);
        }
        Diagnostics::Log(*errorMessage);
        return HRESULT_FROM_WIN32(ERROR_FILE_NOT_FOUND);
    }

    if (formatKey == L"pag") {
        const std::filesystem::path wasmPath = webRoot / L"vendor" / L"libpag.wasm";
        if (!FileExists(wasmPath)) {
            if (errorMessage != nullptr) {
                *errorMessage = FormatMissingPathMessage(L"PAG wasm", wasmPath);
            }
            Diagnostics::Log(*errorMessage);
            return HRESULT_FROM_WIN32(ERROR_FILE_NOT_FOUND);
        }
    }

    if (formatKey == L"vap") {
        const std::filesystem::path configParserPath = webRoot / L"vap-config-parser.js";
        if (!FileExists(configParserPath)) {
            if (errorMessage != nullptr) {
                *errorMessage = FormatMissingPathMessage(L"VAP config parser", configParserPath);
            }
            Diagnostics::Log(*errorMessage);
            return HRESULT_FROM_WIN32(ERROR_FILE_NOT_FOUND);
        }
    }

    std::filesystem::path localAppDataDirectory;
    result = ResolveLocalAppDataDirectory(&localAppDataDirectory, errorMessage);
    if (FAILED(result)) {
        Diagnostics::LogHResult(L"ResolveLocalAppDataDirectory", result);
        return result;
    }

    const std::filesystem::path userDataRoot = localAppDataDirectory / L"BandianPreviewHandler" / L"WebView2";
    std::error_code createError;
    std::filesystem::create_directories(userDataRoot, createError);
    if (createError) {
        if (errorMessage != nullptr) {
            *errorMessage = L"Unable to create the WebView2 user data directory.";
        }
        Diagnostics::Log(*errorMessage);
        return HRESULT_FROM_WIN32(createError.value());
    }

    PreviewAssetPaths resolvedPaths;
    resolvedPaths.formatKey = formatKey;
    resolvedPaths.fileName = std::filesystem::path(filePath).filename().wstring();
    resolvedPaths.installRoot = moduleDirectory.wstring();
    resolvedPaths.webRoot = webRoot.wstring();
    resolvedPaths.previewPagePath = previewPagePath.wstring();
    resolvedPaths.virtualHostName = L"bandian-preview.local";
    resolvedPaths.previewPageUrl = L"https://" + resolvedPaths.virtualHostName + L"/" + previewPagePath.filename().wstring();
    resolvedPaths.userDataRoot = userDataRoot.wstring();
    Diagnostics::Log(L"Preview assets resolved successfully.");
    *paths = std::move(resolvedPaths);
    return S_OK;
}

} // namespace Bandian::PreviewHandler
