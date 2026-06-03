#pragma once

#include <ShObjIdl.h>
#include <ocidl.h>
#include <oleidl.h>
#include <windows.h>

#include <memory>
#include <string>

namespace Bandian::PreviewHandler {

class WebViewPreviewHost;

class PreviewHandler final : public IPreviewHandler, public IInitializeWithFile, public IObjectWithSite, public IOleWindow {
public:
    PreviewHandler();

    IFACEMETHODIMP QueryInterface(REFIID riid, void** object) override;
    IFACEMETHODIMP_(ULONG) AddRef() override;
    IFACEMETHODIMP_(ULONG) Release() override;

    IFACEMETHODIMP SetWindow(HWND parent, const RECT* rect) override;
    IFACEMETHODIMP SetRect(const RECT* rect) override;
    IFACEMETHODIMP DoPreview() override;
    IFACEMETHODIMP Unload() override;
    IFACEMETHODIMP SetFocus() override;
    IFACEMETHODIMP QueryFocus(HWND* focusWindow) override;
    IFACEMETHODIMP TranslateAccelerator(MSG* message) override;

    IFACEMETHODIMP Initialize(LPCWSTR filePath, DWORD mode) override;

    IFACEMETHODIMP SetSite(IUnknown* site) override;
    IFACEMETHODIMP GetSite(REFIID riid, void** site) override;

    IFACEMETHODIMP GetWindow(HWND* window) override;
    IFACEMETHODIMP ContextSensitiveHelp(BOOL enterMode) override;

    std::wstring DetectFormat(const std::wstring& filePath) const;
    static LRESULT CALLBACK PreviewWndProc(HWND window, UINT message, WPARAM wParam, LPARAM lParam);

private:
    ~PreviewHandler() override;

    HRESULT EnsurePreviewWindow();
    void HandleHostStatus(const std::wstring& message);
    void DestroyPreviewWindow();
    std::wstring BuildPreviewText() const;
    void PaintPreview(HWND window);

    long refCount_;
    HWND parentWindow_;
    HWND previewWindow_;
    RECT previewRect_;
    std::wstring filePath_;
    std::wstring previewStatus_;
    IUnknown* site_;
    std::unique_ptr<WebViewPreviewHost> webViewHost_;
};

} // namespace Bandian::PreviewHandler
