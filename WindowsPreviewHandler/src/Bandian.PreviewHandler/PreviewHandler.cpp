#include "PreviewHandler.h"

namespace Bandian::PreviewHandler {

std::wstring PreviewHandler::DetectFormat(const std::wstring& filePath) const {
    if (filePath.ends_with(L".svga")) {
        return L"svga";
    }
    if (filePath.ends_with(L".pag")) {
        return L"pag";
    }
    return L"unsupported";
}

} // namespace Bandian::PreviewHandler
