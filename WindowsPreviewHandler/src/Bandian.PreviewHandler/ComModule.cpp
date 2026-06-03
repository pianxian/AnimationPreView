#include "ComModule.h"

#include <atomic>

namespace Bandian::PreviewHandler {
namespace {
std::atomic<unsigned long> gObjectCount{0};
std::atomic<unsigned long> gLockCount{0};
HINSTANCE gModuleInstance = nullptr;
} // namespace

void SetModuleInstance(HINSTANCE instance) {
    gModuleInstance = instance;
}

HINSTANCE ModuleInstance() {
    return gModuleInstance;
}

void ModuleAddRef() {
    gObjectCount.fetch_add(1, std::memory_order_relaxed);
}

void ModuleRelease() {
    gObjectCount.fetch_sub(1, std::memory_order_relaxed);
}

void ModuleLock() {
    gLockCount.fetch_add(1, std::memory_order_relaxed);
}

void ModuleUnlock() {
    gLockCount.fetch_sub(1, std::memory_order_relaxed);
}

bool ModuleCanUnload() {
    return gObjectCount.load(std::memory_order_relaxed) == 0 &&
           gLockCount.load(std::memory_order_relaxed) == 0;
}

} // namespace Bandian::PreviewHandler
