#pragma once

#include <windows.h>

namespace Bandian::PreviewHandler {

void SetModuleInstance(HINSTANCE instance);
HINSTANCE ModuleInstance();
void ModuleAddRef();
void ModuleRelease();
void ModuleLock();
void ModuleUnlock();
bool ModuleCanUnload();

} // namespace Bandian::PreviewHandler
