#include "ClassFactory.h"

#include "ComModule.h"
#include "PreviewHandler.h"

#include <new>

namespace Bandian::PreviewHandler {

ClassFactory::ClassFactory() : refCount_(1) {
    ModuleAddRef();
}

ClassFactory::~ClassFactory() {
    ModuleRelease();
}

IFACEMETHODIMP ClassFactory::QueryInterface(REFIID riid, void** object) {
    if (object == nullptr) {
        return E_POINTER;
    }

    *object = nullptr;
    if (riid == IID_IUnknown || riid == IID_IClassFactory) {
        *object = static_cast<IClassFactory*>(this);
        AddRef();
        return S_OK;
    }

    return E_NOINTERFACE;
}

IFACEMETHODIMP_(ULONG) ClassFactory::AddRef() {
    return InterlockedIncrement(&refCount_);
}

IFACEMETHODIMP_(ULONG) ClassFactory::Release() {
    const auto count = InterlockedDecrement(&refCount_);
    if (count == 0) {
        delete this;
    }
    return count;
}

IFACEMETHODIMP ClassFactory::CreateInstance(IUnknown* outer, REFIID riid, void** object) {
    if (object == nullptr) {
        return E_POINTER;
    }

    *object = nullptr;
    if (outer != nullptr) {
        return CLASS_E_NOAGGREGATION;
    }

    auto* previewHandler = new (std::nothrow) PreviewHandler();
    if (previewHandler == nullptr) {
        return E_OUTOFMEMORY;
    }

    const HRESULT result = previewHandler->QueryInterface(riid, object);
    previewHandler->Release();
    return result;
}

IFACEMETHODIMP ClassFactory::LockServer(BOOL lock) {
    if (lock) {
        ModuleLock();
    } else {
        ModuleUnlock();
    }
    return S_OK;
}

} // namespace Bandian::PreviewHandler
