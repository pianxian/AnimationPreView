#pragma once

#include <unknwn.h>

namespace Bandian::PreviewHandler {

class ClassFactory final : public IClassFactory {
public:
    ClassFactory();

    IFACEMETHODIMP QueryInterface(REFIID riid, void** object) override;
    IFACEMETHODIMP_(ULONG) AddRef() override;
    IFACEMETHODIMP_(ULONG) Release() override;
    IFACEMETHODIMP CreateInstance(IUnknown* outer, REFIID riid, void** object) override;
    IFACEMETHODIMP LockServer(BOOL lock) override;

private:
    ~ClassFactory() override;

    long refCount_;
};

} // namespace Bandian::PreviewHandler
