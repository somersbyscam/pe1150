#include <stdint.h>
#include <string.h>

#if defined(__i386__) || defined(__x86_64__)
#include <cpuid.h>
#endif

const char *hudCpu(void) {
#if defined(__i386__) || defined(__x86_64__)
    static char vendor[13];
    unsigned int a, b, c, d;
    if (__get_cpuid(0, &a, &b, &c, &d)) {
        memcpy(vendor, &b, 4);
        memcpy(vendor + 4, &d, 4);
        memcpy(vendor + 8, &c, 4);
        return vendor;
    }
#endif
    return "";
}

#ifdef _WIN32
#define COBJMACROS
#include <windows.h>
#include <dxgi.h>

int64_t hudVideoMemory(const char *renderer) {
    static const GUID factoryId = {0x7b7166ec, 0x21c7, 0x44ae, {0xb2,0x1a,0xc9,0xae,0x32,0x1a,0xe3,0x69}};
    HMODULE dll = LoadLibraryW(L"dxgi.dll");
    if (!dll) return -1;
    typedef HRESULT (WINAPI *CreateFactory)(REFIID, void **);
    CreateFactory create = (CreateFactory)GetProcAddress(dll, "CreateDXGIFactory");
    IDXGIFactory *factory = NULL;
    int64_t bytes = -1;
    if (create && SUCCEEDED(create(&factoryId, (void **)&factory))) {
        for (UINT i = 0; ; ++i) {
            IDXGIAdapter *adapter = NULL;
            if (FAILED(IDXGIFactory_EnumAdapters(factory, i, &adapter))) break;
            DXGI_ADAPTER_DESC desc;
            if (SUCCEEDED(IDXGIAdapter_GetDesc(adapter, &desc))) {
                char name[512];
                if (WideCharToMultiByte(CP_UTF8, 0, desc.Description, -1, name, sizeof(name), NULL, NULL)
                    && name[0] && strstr(renderer, name))
                    bytes = (int64_t)desc.DedicatedVideoMemory;
            }
            IDXGIAdapter_Release(adapter);
            if (bytes >= 0) break;
        }
        IDXGIFactory_Release(factory);
    }
    FreeLibrary(dll);
    return bytes;
}

void hudDisplay(int32_t *width, int32_t *height) {
    MONITORINFO info = {sizeof(info)};
    HMONITOR monitor = MonitorFromWindow(GetActiveWindow(), MONITOR_DEFAULTTOPRIMARY);
    if (GetMonitorInfoW(monitor, &info)) {
        *width = info.rcMonitor.right - info.rcMonitor.left;
        *height = info.rcMonitor.bottom - info.rcMonitor.top;
    }
}
#endif
