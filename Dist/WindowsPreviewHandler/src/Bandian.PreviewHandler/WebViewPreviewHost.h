#pragma once

#include "PreviewAssetResolver.h"

#include <windows.h>
#include <wrl.h>
#include <WebView2.h>

#include <cstddef>
#include <functional>
#include <string>
#include <vector>

namespace Bandian::PreviewHandler {

class WebViewPreviewHost final {
public:
    using StatusCallback = std::function<void(const std::wstring&)>;

    WebViewPreviewHost(HWND hostWindow, StatusCallback statusCallback);

    HRESULT Initialize(const std::wstring& filePath, const std::wstring& formatKey);
    void Resize(const RECT& bounds) const;
    void Destroy();

private:
    HRESULT LoadBootstrapPayload();
    HRESULT StartEnvironmentCreation();
    HRESULT ConfigureWebView();
    HRESULT PostBootstrapMessageIfNeeded();
    void NotifyStatus(const std::wstring& message) const;
    void NotifyFailure(const std::wstring& message);
    std::wstring BuildBootstrapJson() const;

    HWND hostWindow_;
    StatusCallback statusCallback_;
    PreviewAssetPaths assetPaths_;
    std::wstring filePath_;
    std::wstring bootstrapJson_;
    std::vector<std::byte> fileBytes_;
    bool bootstrapPosted_;

    Microsoft::WRL::ComPtr<ICoreWebView2Environment> environment_;
    Microsoft::WRL::ComPtr<ICoreWebView2Controller> controller_;
    Microsoft::WRL::ComPtr<ICoreWebView2> webView_;
    EventRegistrationToken navigationCompletedToken_{};
    EventRegistrationToken webMessageReceivedToken_{};
    EventRegistrationToken processFailedToken_{};
};

} // namespace Bandian::PreviewHandler
