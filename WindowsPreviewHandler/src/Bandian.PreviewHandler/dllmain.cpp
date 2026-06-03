#include "ClassFactory.h"
#include "ComModule.h"
#include "Diagnostics.h"
#include "Guids.h"

#include <windows.h>

#include <new>

using Bandian::PreviewHandler::CLSID_BandianPreviewHandler;
using Bandian::PreviewHandler::ClassFactory;
using Bandian::PreviewHandler::ModuleCanUnload;
using Bandian::PreviewHandler::SetModuleInstance;

BOOL APIENTRY DllMain(HMODULE module, DWORD reason, LPVOID) {
    if (reason == DLL_PROCESS_ATTACH) {
        SetModuleInstance(module);
        DisableThreadLibraryCalls(module);
        Bandian::PreviewHandler::Diagnostics::Log(L"DLL_PROCESS_ATTACH");
    }
    return TRUE;
}

extern "C" STDAPI DllGetClassObject(REFCLSID classId, REFIID riid, void** object) {
    if (object == nullptr) {
        return E_POINTER;
    }
    *object = nullptr;
    Bandian::PreviewHandler::Diagnostics::Log(L"DllGetClassObject called.");

    if (classId != CLSID_BandianPreviewHandler) {
        Bandian::PreviewHandler::Diagnostics::Log(L"DllGetClassObject rejected unexpected CLSID.");
        return CLASS_E_CLASSNOTAVAILABLE;
    }

    auto* factory = new (std::nothrow) ClassFactory();
    if (factory == nullptr) {
        return E_OUTOFMEMORY;
    }

    const HRESULT result = factory->QueryInterface(riid, object);
    if (FAILED(result)) {
        Bandian::PreviewHandler::Diagnostics::LogHResult(L"ClassFactory::QueryInterface", result);
    }
    factory->Release();
    return result;
}

extern "C" STDAPI DllCanUnloadNow() {
    return ModuleCanUnload() ? S_OK : S_FALSE;
}
