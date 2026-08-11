#include "PreviewHandler.h"

#include "ComModule.h"
#include "Diagnostics.h"
#include "WebViewPreviewHost.h"

#include <algorithm>
#include <cwctype>
#include <new>
#include <sstream>

namespace Bandian::PreviewHandler {
namespace {
constexpr wchar_t kPreviewWindowClass[] = L"BandianPreviewHandlerWindow";

std::wstring ToLower(std::wstring value) {
    std::transform(value.begin(), value.end(), value.begin(), [](wchar_t character) {
        return static_cast<wchar_t>(towlower(character));
    });
    return value;
}

HRESULT RegisterPreviewWindowClass() {
    static ATOM atom = 0;
    if (atom != 0) {
        return S_OK;
    }

    WNDCLASSEXW windowClass{};
    windowClass.cbSize = sizeof(windowClass);
    windowClass.hInstance = ModuleInstance();
    windowClass.lpfnWndProc = PreviewHandler::PreviewWndProc;
    windowClass.lpszClassName = kPreviewWindowClass;
    windowClass.hCursor = LoadCursor(nullptr, IDC_ARROW);
    windowClass.hbrBackground = reinterpret_cast<HBRUSH>(COLOR_WINDOW + 1);

    atom = RegisterClassExW(&windowClass);
    return atom == 0 ? HRESULT_FROM_WIN32(GetLastError()) : S_OK;
}
} // namespace

PreviewHandler::PreviewHandler()
    : refCount_(1),
      parentWindow_(nullptr),
      previewWindow_(nullptr),
      previewRect_{0, 0, 0, 0},
      site_(nullptr) {
    ModuleAddRef();
    Diagnostics::Log(L"PreviewHandler constructed.");
}

PreviewHandler::~PreviewHandler() {
    Diagnostics::Log(L"PreviewHandler destructing.");
    DestroyPreviewWindow();
    if (site_ != nullptr) {
        site_->Release();
    }
    ModuleRelease();
}

IFACEMETHODIMP PreviewHandler::QueryInterface(REFIID riid, void** object) {
    if (object == nullptr) {
        return E_POINTER;
    }

    *object = nullptr;
    if (riid == IID_IUnknown || riid == IID_IPreviewHandler) {
        *object = static_cast<IPreviewHandler*>(this);
    } else if (riid == IID_IInitializeWithFile) {
        *object = static_cast<IInitializeWithFile*>(this);
    } else if (riid == IID_IObjectWithSite) {
        *object = static_cast<IObjectWithSite*>(this);
    } else if (riid == IID_IOleWindow) {
        *object = static_cast<IOleWindow*>(this);
    } else {
        return E_NOINTERFACE;
    }

    AddRef();
    return S_OK;
}

IFACEMETHODIMP_(ULONG) PreviewHandler::AddRef() {
    return InterlockedIncrement(&refCount_);
}

IFACEMETHODIMP_(ULONG) PreviewHandler::Release() {
    const auto count = InterlockedDecrement(&refCount_);
    if (count == 0) {
        delete this;
    }
    return count;
}

IFACEMETHODIMP PreviewHandler::SetWindow(HWND parent, const RECT* rect) {
    parentWindow_ = parent;
    Diagnostics::Log(L"PreviewHandler::SetWindow invoked.");
    if (rect != nullptr) {
        previewRect_ = *rect;
    }

    if (previewWindow_ != nullptr) {
        SetParent(previewWindow_, parentWindow_);
        SetRect(&previewRect_);
    }

    return S_OK;
}

IFACEMETHODIMP PreviewHandler::SetRect(const RECT* rect) {
    if (rect == nullptr) {
        return E_INVALIDARG;
    }

    Diagnostics::Log(L"PreviewHandler::SetRect invoked.");
    previewRect_ = *rect;
    if (previewWindow_ != nullptr) {
        SetWindowPos(
            previewWindow_,
            nullptr,
            previewRect_.left,
            previewRect_.top,
            previewRect_.right - previewRect_.left,
            previewRect_.bottom - previewRect_.top,
            SWP_NOZORDER | SWP_NOACTIVATE
        );
        if (webViewHost_ != nullptr) {
            RECT clientRect{};
            GetClientRect(previewWindow_, &clientRect);
            webViewHost_->Resize(clientRect);
        }
    }

    return S_OK;
}

IFACEMETHODIMP PreviewHandler::DoPreview() {
    Diagnostics::Log(L"PreviewHandler::DoPreview invoked.");
    return EnsurePreviewWindow();
}

IFACEMETHODIMP PreviewHandler::Unload() {
    Diagnostics::Log(L"PreviewHandler::Unload invoked.");
    DestroyPreviewWindow();
    return S_OK;
}

IFACEMETHODIMP PreviewHandler::SetFocus() {
    if (previewWindow_ != nullptr) {
        ::SetFocus(previewWindow_);
        return S_OK;
    }
    return S_FALSE;
}

IFACEMETHODIMP PreviewHandler::QueryFocus(HWND* focusWindow) {
    if (focusWindow == nullptr) {
        return E_POINTER;
    }
    *focusWindow = ::GetFocus();
    return *focusWindow == nullptr ? HRESULT_FROM_WIN32(GetLastError()) : S_OK;
}

IFACEMETHODIMP PreviewHandler::TranslateAccelerator(MSG*) {
    return S_FALSE;
}

IFACEMETHODIMP PreviewHandler::Initialize(LPCWSTR filePath, DWORD) {
    if (filePath == nullptr) {
        return E_INVALIDARG;
    }
    filePath_ = filePath;
    Diagnostics::Log(L"PreviewHandler::Initialize received file path.");
    return S_OK;
}

IFACEMETHODIMP PreviewHandler::SetSite(IUnknown* site) {
    if (site != nullptr) {
        site->AddRef();
    }
    if (site_ != nullptr) {
        site_->Release();
    }
    site_ = site;
    return S_OK;
}

IFACEMETHODIMP PreviewHandler::GetSite(REFIID riid, void** site) {
    if (site == nullptr) {
        return E_POINTER;
    }
    *site = nullptr;
    return site_ == nullptr ? E_FAIL : site_->QueryInterface(riid, site);
}

IFACEMETHODIMP PreviewHandler::GetWindow(HWND* window) {
    if (window == nullptr) {
        return E_POINTER;
    }
    *window = previewWindow_ != nullptr ? previewWindow_ : parentWindow_;
    return *window == nullptr ? E_FAIL : S_OK;
}

IFACEMETHODIMP PreviewHandler::ContextSensitiveHelp(BOOL) {
    return E_NOTIMPL;
}

std::wstring PreviewHandler::DetectFormat(const std::wstring& filePath) const {
    const auto lowerPath = ToLower(filePath);
    if (lowerPath.ends_with(L".svga")) {
        return L"SVGA";
    }
    if (lowerPath.ends_with(L".pag")) {
        return L"PAG";
    }
    if (lowerPath.ends_with(L".mp4")) {
        return L"VAP";
    }
    return L"Unsupported";
}

LRESULT CALLBACK PreviewHandler::PreviewWndProc(HWND window, UINT message, WPARAM wParam, LPARAM lParam) {
    if (message == WM_NCCREATE) {
        auto* createStruct = reinterpret_cast<CREATESTRUCTW*>(lParam);
        SetWindowLongPtrW(window, GWLP_USERDATA, reinterpret_cast<LONG_PTR>(createStruct->lpCreateParams));
    }

    auto* handler = reinterpret_cast<PreviewHandler*>(GetWindowLongPtrW(window, GWLP_USERDATA));
    switch (message) {
    case WM_PAINT:
        if (handler != nullptr) {
            handler->PaintPreview(window);
            return 0;
        }
        break;
    case WM_ERASEBKGND:
        return 1;
    case WM_SIZE:
        if (handler != nullptr && handler->webViewHost_ != nullptr) {
            RECT clientRect{};
            GetClientRect(window, &clientRect);
            handler->webViewHost_->Resize(clientRect);
        }
        break;
    default:
        break;
    }

    return DefWindowProcW(window, message, wParam, lParam);
}

HRESULT PreviewHandler::EnsurePreviewWindow() {
    if (parentWindow_ == nullptr) {
        Diagnostics::Log(L"EnsurePreviewWindow aborted because parentWindow_ is null.");
        return E_FAIL;
    }

    const HRESULT registerResult = RegisterPreviewWindowClass();
    if (FAILED(registerResult)) {
        Diagnostics::LogHResult(L"RegisterPreviewWindowClass", registerResult);
        return registerResult;
    }

    if (previewWindow_ == nullptr) {
        previewWindow_ = CreateWindowExW(
            0,
            kPreviewWindowClass,
            L"",
            WS_CHILD | WS_VISIBLE,
            previewRect_.left,
            previewRect_.top,
            previewRect_.right - previewRect_.left,
            previewRect_.bottom - previewRect_.top,
            parentWindow_,
            nullptr,
            ModuleInstance(),
            this
        );

        if (previewWindow_ == nullptr) {
            Diagnostics::LogHResult(L"CreateWindowExW", HRESULT_FROM_WIN32(GetLastError()));
            return HRESULT_FROM_WIN32(GetLastError());
        }

        Diagnostics::Log(L"PreviewHandler child window created.");
    }

    if (filePath_.empty()) {
        previewStatus_ = L"Preview file path has not been initialized.";
        Diagnostics::Log(L"EnsurePreviewWindow found empty file path.");
        InvalidateRect(previewWindow_, nullptr, TRUE);
        return S_OK;
    }

    if (webViewHost_ == nullptr) {
        const auto detectedFormat = ToLower(DetectFormat(filePath_));
        if (detectedFormat == L"unsupported") {
            previewStatus_ = L"Unsupported file format for Preview Pane.";
            InvalidateRect(previewWindow_, nullptr, TRUE);
            return S_OK;
        }

        previewStatus_ = L"Preparing WebView2 preview host...";
        Diagnostics::Log(L"Creating WebViewPreviewHost.");
        webViewHost_ = std::make_unique<WebViewPreviewHost>(
            previewWindow_,
            [this](const std::wstring& message) {
                HandleHostStatus(message);
            }
        );
        const HRESULT hostResult = webViewHost_->Initialize(filePath_, detectedFormat);
        if (FAILED(hostResult)) {
            Diagnostics::LogHResult(L"WebViewPreviewHost::Initialize", hostResult);
            webViewHost_.reset();
        }
    }

    if (webViewHost_ != nullptr) {
        RECT clientRect{};
        GetClientRect(previewWindow_, &clientRect);
        webViewHost_->Resize(clientRect);
    }

    InvalidateRect(previewWindow_, nullptr, TRUE);
    return S_OK;
}

void PreviewHandler::HandleHostStatus(const std::wstring& message) {
    Diagnostics::Log(L"Preview status: " + message);
    if (message.starts_with(L"state:")) {
        previewStatus_ = message.substr(6);
    } else if (message.starts_with(L"error:")) {
        previewStatus_ = message.substr(6);
    } else {
        previewStatus_ = message;
    }

    if (previewWindow_ != nullptr) {
        InvalidateRect(previewWindow_, nullptr, TRUE);
    }
}

void PreviewHandler::DestroyPreviewWindow() {
    if (webViewHost_ != nullptr) {
        webViewHost_->Destroy();
        webViewHost_.reset();
    }

    if (previewWindow_ != nullptr) {
        DestroyWindow(previewWindow_);
        previewWindow_ = nullptr;
    }
}

std::wstring PreviewHandler::BuildPreviewText() const {
    std::wstringstream stream;
    stream << L"Bandian Preview Handler\n\n";
    stream << L"Format: " << DetectFormat(filePath_) << L"\n";
    stream << L"File: " << (filePath_.empty() ? L"(not initialized)" : filePath_) << L"\n\n";
    stream << L"Windows Explorer Preview host is active.\n";
    stream << L"Status: " << (previewStatus_.empty() ? L"Loading preview..." : previewStatus_);
    return stream.str();
}

void PreviewHandler::PaintPreview(HWND window) {
    PAINTSTRUCT paint{};
    HDC dc = BeginPaint(window, &paint);
    RECT clientRect{};
    GetClientRect(window, &clientRect);

    HBRUSH backgroundBrush = CreateSolidBrush(RGB(18, 22, 26));
    FillRect(dc, &clientRect, backgroundBrush);
    DeleteObject(backgroundBrush);

    HFONT font = CreateFontW(
        22,
        0,
        0,
        0,
        FW_SEMIBOLD,
        FALSE,
        FALSE,
        FALSE,
        DEFAULT_CHARSET,
        OUT_DEFAULT_PRECIS,
        CLIP_DEFAULT_PRECIS,
        CLEARTYPE_QUALITY,
        DEFAULT_PITCH | FF_SWISS,
        L"Segoe UI"
    );
    HGDIOBJ oldFont = SelectObject(dc, font);

    SetBkMode(dc, TRANSPARENT);
    SetTextColor(dc, RGB(225, 42, 42));

    RECT textRect = clientRect;
    InflateRect(&textRect, -28, -28);
    const auto text = BuildPreviewText();
    DrawTextW(dc, text.c_str(), -1, &textRect, DT_LEFT | DT_TOP | DT_WORDBREAK);

    SelectObject(dc, oldFont);
    DeleteObject(font);
    EndPaint(window, &paint);
}

} // namespace Bandian::PreviewHandler
