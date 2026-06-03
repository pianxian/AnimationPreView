#pragma once

#include <string>

namespace Bandian::PreviewHandler {

class PreviewHandler {
public:
    std::wstring DetectFormat(const std::wstring& filePath) const;
};

} // namespace Bandian::PreviewHandler
