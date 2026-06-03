#include "WebViewPreviewHost.h"

#include "Diagnostics.h"

#include <windows.h>

#include <cstddef>
#include <filesystem>
#include <fstream>
#include <iomanip>
#include <sstream>

namespace Bandian::PreviewHandler {
namespace {
using Microsoft::WRL::Callback;
using Microsoft::WRL::ComPtr;

std::wstring FormatHResult(HRESULT result) {
    std::wstringstream stream;
    stream << L"0x" << std::hex << std::uppercase << static_cast<unsigned long>(result);
    return stream.str();
}

std::wstring JsonEscape(const std::wstring& value) {
    std::wstring escaped;
    escaped.reserve(value.size() + 16);
    for (const wchar_t character : value) {
        switch (character) {
        case L'\\':
            escaped += L"\\\\";
            break;
        case L'"':
            escaped += L"\\\"";
            break;
        case L'\n':
            escaped += L"\\n";
            break;
        case L'\r':
            escaped += L"\\r";
            break;
        case L'\t':
            escaped += L"\\t";
            break;
        default:
            escaped.push_back(character);
            break;
        }
    }
    return escaped;
}

std::wstring Base64Encode(const std::vector<std::byte>& bytes) {
    static constexpr wchar_t kAlphabet[] = L"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    std::wstring encoded;
    encoded.reserve(((bytes.size() + 2) / 3) * 4);

    for (size_t index = 0; index < bytes.size(); index += 3) {
        const auto byte0 = static_cast<unsigned int>(std::to_integer<unsigned char>(bytes[index]));
        const auto byte1 = index + 1 < bytes.size() ? static_cast<unsigned int>(std::to_integer<unsigned char>(bytes[index + 1])) : 0U;
        const auto byte2 = index + 2 < bytes.size() ? static_cast<unsigned int>(std::to_integer<unsigned char>(bytes[index + 2])) : 0U;

        encoded.push_back(kAlphabet[(byte0 >> 2) & 0x3F]);
        encoded.push_back(kAlphabet[((byte0 & 0x03) << 4) | ((byte1 >> 4) & 0x0F)]);
        encoded.push_back(index + 1 < bytes.size() ? kAlphabet[((byte1 & 0x0F) << 2) | ((byte2 >> 6) & 0x03)] : L'=');
        encoded.push_back(index + 2 < bytes.size() ? kAlphabet[byte2 & 0x3F] : L'=');
    }

    return encoded;
}

HRESULT ReadBinaryFile(const std::wstring& filePath, std::vector<std::byte>* bytes) {
    if (bytes == nullptr) {
        return E_POINTER;
    }

    std::ifstream input(std::filesystem::path(filePath), std::ios::binary);
    if (!input.is_open()) {
        return HRESULT_FROM_WIN32(ERROR_FILE_NOT_FOUND);
    }

    input.seekg(0, std::ios::end);
    const std::streamoff fileSize = input.tellg();
    if (fileSize < 0) {
        return E_FAIL;
    }
    input.seekg(0, std::ios::beg);

    std::vector<std::byte> fileBytes(static_cast<size_t>(fileSize));
    if (!fileBytes.empty()) {
        input.read(reinterpret_cast<char*>(fileBytes.data()), fileSize);
        if (!input) {
            return E_FAIL;
        }
    }

    *bytes = std::move(fileBytes);
    return S_OK;
}

} // namespace

WebViewPreviewHost::WebViewPreviewHost(HWND hostWindow, StatusCallback statusCallback)
    : hostWindow_(hostWindow),
      statusCallback_(std::move(statusCallback)),
      bootstrapPosted_(false) {}

HRESULT WebViewPreviewHost::Initialize(const std::wstring& filePath, const std::wstring& formatKey) {
    filePath_ = filePath;
    Diagnostics::Log(L"WebViewPreviewHost::Initialize start.");

    std::wstring errorMessage;
    const HRESULT resolveResult = PreviewAssetResolver::Resolve(filePath, formatKey, &assetPaths_, &errorMessage);
    if (FAILED(resolveResult)) {
        Diagnostics::Log(L"PreviewAssetResolver failure: " + errorMessage);
        NotifyFailure(errorMessage.empty() ? L"Unable to resolve preview assets." : errorMessage);
        return resolveResult;
    }

    const HRESULT payloadResult = LoadBootstrapPayload();
    if (FAILED(payloadResult)) {
        Diagnostics::LogHResult(L"LoadBootstrapPayload", payloadResult);
        NotifyFailure(L"Unable to read preview file payload.");
        return payloadResult;
    }

    bootstrapJson_ = BuildBootstrapJson();
    Diagnostics::Log(L"WebViewPreviewHost prepared bootstrap payload.");
    NotifyStatus(L"Loading WebView2 renderer...");
    return StartEnvironmentCreation();
}

void WebViewPreviewHost::Resize(const RECT& bounds) const {
    if (controller_ != nullptr) {
        controller_->put_Bounds(bounds);
    }
}

void WebViewPreviewHost::Destroy() {
    if (webView_ != nullptr) {
        if (navigationCompletedToken_.value != 0) {
            webView_->remove_NavigationCompleted(navigationCompletedToken_);
        }
        if (webMessageReceivedToken_.value != 0) {
            webView_->remove_WebMessageReceived(webMessageReceivedToken_);
        }
        if (processFailedToken_.value != 0) {
            webView_->remove_ProcessFailed(processFailedToken_);
        }
    }

    if (controller_ != nullptr) {
        controller_->Close();
    }

    webView_.Reset();
    controller_.Reset();
    environment_.Reset();
    bootstrapPosted_ = false;
}

HRESULT WebViewPreviewHost::LoadBootstrapPayload() {
    fileBytes_.clear();
    const HRESULT result = ReadBinaryFile(filePath_, &fileBytes_);
    if (FAILED(result)) {
        return result;
    }
    return S_OK;
}

HRESULT WebViewPreviewHost::StartEnvironmentCreation() {
    Diagnostics::Log(L"Creating CoreWebView2 environment.");
    const HRESULT result = CreateCoreWebView2EnvironmentWithOptions(
        nullptr,
        assetPaths_.userDataRoot.c_str(),
        nullptr,
        Callback<ICoreWebView2CreateCoreWebView2EnvironmentCompletedHandler>(
            [this](HRESULT environmentResult, ICoreWebView2Environment* createdEnvironment) -> HRESULT {
                if (FAILED(environmentResult) || createdEnvironment == nullptr) {
                    Diagnostics::LogHResult(L"CreateCoreWebView2EnvironmentWithOptions callback", environmentResult);
                    NotifyFailure(L"WebView2 environment creation failed (" + FormatHResult(environmentResult) + L").");
                    return environmentResult;
                }

                environment_ = createdEnvironment;
                Diagnostics::Log(L"CoreWebView2 environment created.");
                return environment_->CreateCoreWebView2Controller(
                    hostWindow_,
                    Callback<ICoreWebView2CreateCoreWebView2ControllerCompletedHandler>(
                        [this](HRESULT controllerResult, ICoreWebView2Controller* createdController) -> HRESULT {
                            if (FAILED(controllerResult) || createdController == nullptr) {
                                Diagnostics::LogHResult(L"CreateCoreWebView2Controller callback", controllerResult);
                                NotifyFailure(L"WebView2 controller creation failed (" + FormatHResult(controllerResult) + L").");
                                return controllerResult;
                            }

                            controller_ = createdController;
                            Diagnostics::Log(L"CoreWebView2 controller created.");
                            controller_->get_CoreWebView2(&webView_);
                            if (webView_ == nullptr) {
                                Diagnostics::Log(L"CoreWebView2 controller returned null webView.");
                                NotifyFailure(L"WebView2 returned a null CoreWebView2 instance.");
                                return E_UNEXPECTED;
                            }
                            const HRESULT configureResult = ConfigureWebView();
                            if (FAILED(configureResult)) {
                                Diagnostics::LogHResult(L"ConfigureWebView", configureResult);
                                NotifyFailure(L"WebView2 setup failed (" + FormatHResult(configureResult) + L").");
                                return configureResult;
                            }

                            RECT clientRect{};
                            GetClientRect(hostWindow_, &clientRect);
                            Resize(clientRect);
                            controller_->put_IsVisible(TRUE);
                            Diagnostics::Log(L"Navigating to preview page.");
                            return webView_->Navigate(assetPaths_.previewPageUrl.c_str());
                        }
                    ).Get()
                );
            }
        ).Get()
    );

    if (FAILED(result)) {
        Diagnostics::LogHResult(L"CreateCoreWebView2EnvironmentWithOptions", result);
        NotifyFailure(L"WebView2 loader is unavailable (" + FormatHResult(result) + L").");
    }
    return result;
}

HRESULT WebViewPreviewHost::ConfigureWebView() {
    if (webView_ == nullptr) {
        return E_UNEXPECTED;
    }

    ComPtr<ICoreWebView2Settings> settings;
    HRESULT result = webView_->get_Settings(&settings);
    if (FAILED(result) || settings == nullptr) {
        return FAILED(result) ? result : E_UNEXPECTED;
    }

    settings->put_IsStatusBarEnabled(FALSE);
    settings->put_AreDefaultContextMenusEnabled(FALSE);
    settings->put_AreDefaultScriptDialogsEnabled(FALSE);
    settings->put_AreDevToolsEnabled(FALSE);
    settings->put_IsZoomControlEnabled(FALSE);

    ComPtr<ICoreWebView2_3> webView3;
    result = webView_.As(&webView3);
    if (FAILED(result) || webView3 == nullptr) {
        return FAILED(result) ? result : E_NOINTERFACE;
    }

    result = webView3->SetVirtualHostNameToFolderMapping(
        assetPaths_.virtualHostName.c_str(),
        assetPaths_.webRoot.c_str(),
        COREWEBVIEW2_HOST_RESOURCE_ACCESS_KIND_DENY_CORS
    );
    if (FAILED(result)) {
        Diagnostics::LogHResult(L"SetVirtualHostNameToFolderMapping", result);
        return result;
    }

    result = webView_->add_NavigationCompleted(
        Callback<ICoreWebView2NavigationCompletedEventHandler>(
            [this](ICoreWebView2*, ICoreWebView2NavigationCompletedEventArgs* args) -> HRESULT {
                BOOL isSuccess = FALSE;
                if (args != nullptr) {
                    args->get_IsSuccess(&isSuccess);
                }

                if (!isSuccess) {
                    Diagnostics::Log(L"Preview page navigation failed.");
                    NotifyFailure(L"Preview page navigation failed.");
                } else {
                    Diagnostics::Log(L"Preview page navigation completed.");
                    NotifyStatus(L"Preview page loaded. Waiting for renderer...");
                }
                return S_OK;
            }
        ).Get(),
        &navigationCompletedToken_
    );
    if (FAILED(result)) {
        return result;
    }

    result = webView_->add_WebMessageReceived(
        Callback<ICoreWebView2WebMessageReceivedEventHandler>(
            [this](ICoreWebView2*, ICoreWebView2WebMessageReceivedEventArgs* args) -> HRESULT {
                if (args == nullptr) {
                    return S_OK;
                }

                LPWSTR messagePointer = nullptr;
                const HRESULT messageResult = args->TryGetWebMessageAsString(&messagePointer);
                if (FAILED(messageResult) || messagePointer == nullptr) {
                    return S_OK;
                }

                const std::wstring message(messagePointer);
                CoTaskMemFree(messagePointer);

                if (message == L"state:bridge-ready") {
                    Diagnostics::Log(L"Bridge ready signal received.");
                    return PostBootstrapMessageIfNeeded();
                }

                Diagnostics::Log(L"Web message received: " + message);
                NotifyStatus(message);
                return S_OK;
            }
        ).Get(),
        &webMessageReceivedToken_
    );
    if (FAILED(result)) {
        return result;
    }

    result = webView_->add_ProcessFailed(
        Callback<ICoreWebView2ProcessFailedEventHandler>(
            [this](ICoreWebView2*, ICoreWebView2ProcessFailedEventArgs*) -> HRESULT {
                Diagnostics::Log(L"WebView2 renderer process failed.");
                NotifyFailure(L"WebView2 renderer process failed inside prevhost.exe.");
                return S_OK;
            }
        ).Get(),
        &processFailedToken_
    );
    return result;
}

HRESULT WebViewPreviewHost::PostBootstrapMessageIfNeeded() {
    if (bootstrapPosted_ || webView_ == nullptr) {
        return S_OK;
    }

    bootstrapPosted_ = true;
    const HRESULT result = webView_->PostWebMessageAsJson(bootstrapJson_.c_str());
    if (FAILED(result)) {
        Diagnostics::LogHResult(L"PostWebMessageAsJson", result);
        NotifyFailure(L"Unable to send preview payload to the renderer.");
        bootstrapPosted_ = false;
        return result;
    }

    Diagnostics::Log(L"Bootstrap payload sent to renderer.");
    NotifyStatus(L"Preview payload delivered.");
    return S_OK;
}

void WebViewPreviewHost::NotifyStatus(const std::wstring& message) const {
    if (statusCallback_) {
        statusCallback_(message);
    }
}

void WebViewPreviewHost::NotifyFailure(const std::wstring& message) {
    if (statusCallback_) {
        statusCallback_(L"error:" + message);
    }
}

std::wstring WebViewPreviewHost::BuildBootstrapJson() const {
    std::wstringstream stream;
    stream << L"{";
    stream << L"\"type\":\"preview-bootstrap\",";
    stream << L"\"format\":\"" << JsonEscape(assetPaths_.formatKey) << L"\",";
    stream << L"\"fileName\":\"" << JsonEscape(assetPaths_.fileName) << L"\",";
    stream << L"\"fullPath\":\"" << JsonEscape(filePath_) << L"\",";
    stream << L"\"payloadBase64\":\"" << Base64Encode(fileBytes_) << L"\"";
    stream << L"}";
    return stream.str();
}

} // namespace Bandian::PreviewHandler
