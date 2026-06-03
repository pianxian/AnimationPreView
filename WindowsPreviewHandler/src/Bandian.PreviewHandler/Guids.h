#pragma once

#include <guiddef.h>

namespace Bandian::PreviewHandler {

inline constexpr wchar_t kPreviewHandlerClsid[] = L"{D5875B64-6C54-4841-A5F8-CF5A68320019}";
inline constexpr wchar_t kPreviewHandlerHostAppId[] = L"{6D2B5079-2F0B-48DD-AB7F-97CEC514D30B}";
inline constexpr GUID CLSID_BandianPreviewHandler = {
    0xd5875b64,
    0x6c54,
    0x4841,
    {0xa5, 0xf8, 0xcf, 0x5a, 0x68, 0x32, 0x00, 0x19}
};

} // namespace Bandian::PreviewHandler
