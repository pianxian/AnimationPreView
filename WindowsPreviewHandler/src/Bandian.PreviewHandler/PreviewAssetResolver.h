#pragma once

#include <windows.h>

#include <string>

namespace Bandian::PreviewHandler {

struct PreviewAssetPaths final {
    std::wstring formatKey;
    std::wstring fileName;
    std::wstring installRoot;
    std::wstring webRoot;
    std::wstring previewPagePath;
    std::wstring previewPageUrl;
    std::wstring virtualHostName;
    std::wstring userDataRoot;
};

class PreviewAssetResolver final {
public:
    static HRESULT Resolve(const std::wstring& filePath, const std::wstring& formatKey, PreviewAssetPaths* paths, std::wstring* errorMessage);
};

} // namespace Bandian::PreviewHandler
