#pragma once

#include <string_view>

namespace Bandian::PreviewHandler::Diagnostics {

void Log(std::wstring_view message);
void LogHResult(std::wstring_view scope, long result);

} // namespace Bandian::PreviewHandler::Diagnostics
