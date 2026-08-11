#include "Diagnostics.h"

#include <ShlObj.h>
#include <windows.h>

#include <filesystem>
#include <fstream>
#include <iomanip>
#include <mutex>
#include <sstream>

namespace Bandian::PreviewHandler::Diagnostics {
namespace {

std::mutex gLogMutex;

std::filesystem::path ResolveLogPath() {
    PWSTR knownFolderPath = nullptr;
    const HRESULT result = SHGetKnownFolderPath(FOLDERID_LocalAppData, KF_FLAG_DEFAULT, nullptr, &knownFolderPath);
    if (FAILED(result) || knownFolderPath == nullptr) {
        if (knownFolderPath != nullptr) {
            CoTaskMemFree(knownFolderPath);
        }
        return std::filesystem::temp_directory_path() / "BandianPreviewHandler.log";
    }

    // Keep diagnostics in LocalAppData so prevhost.exe can write without needing admin rights.
    std::filesystem::path directory = std::filesystem::path(knownFolderPath) / "BandianPreviewHandler";
    CoTaskMemFree(knownFolderPath);

    std::error_code errorCode;
    std::filesystem::create_directories(directory, errorCode);
    if (errorCode) {
        return std::filesystem::temp_directory_path() / "BandianPreviewHandler.log";
    }

    return directory / "BandianPreviewHandler.log";
}

std::wstring CurrentTimestamp() {
    SYSTEMTIME systemTime{};
    GetLocalTime(&systemTime);

    std::wstringstream stream;
    stream << std::setfill(L'0')
           << systemTime.wYear << L"-"
           << std::setw(2) << systemTime.wMonth << L"-"
           << std::setw(2) << systemTime.wDay << L" "
           << std::setw(2) << systemTime.wHour << L":"
           << std::setw(2) << systemTime.wMinute << L":"
           << std::setw(2) << systemTime.wSecond << L"."
           << std::setw(3) << systemTime.wMilliseconds;
    return stream.str();
}

} // namespace

void Log(std::wstring_view message) {
    std::lock_guard<std::mutex> lock(gLogMutex);

    std::wofstream output(ResolveLogPath(), std::ios::app);
    if (!output.is_open()) {
        return;
    }

    output << L"[" << CurrentTimestamp() << L"] " << message << L"\n";
}

void LogHResult(std::wstring_view scope, long result) {
    std::wstringstream stream;
    stream << scope << L" failed with HRESULT=0x"
           << std::hex << std::uppercase
           << static_cast<unsigned long>(result);
    Log(stream.str());
}

} // namespace Bandian::PreviewHandler::Diagnostics
