#if defined(_WIN32)
#define COBJMACROS
#include <windows.h>
#include <shlobj.h>
#include <shobjidl.h>
#include <shlwapi.h>
#include <wchar.h>

unsigned long hound_drives(void) {
    return GetLogicalDrives();
}

long hound_copy_path(const wchar_t *text) {
    SIZE_T bytes = (wcslen(text) + 1) * sizeof(wchar_t);
    HGLOBAL buffer = GlobalAlloc(GMEM_MOVEABLE, bytes);
    if (!buffer) return ERROR_OUTOFMEMORY;
    void *data = GlobalLock(buffer);
    if (!data) { GlobalFree(buffer); return ERROR_OUTOFMEMORY; }
    memcpy(data, text, bytes);
    GlobalUnlock(buffer);
    /* A real owner is required: OpenClipboard(NULL) followed by EmptyClipboard
       leaves a null owner and can fail to publish clipboard data. */
    HWND owner = CreateWindowExW(0, L"STATIC", L"", 0, 0, 0, 0, 0, HWND_MESSAGE, NULL, NULL, NULL);
    DWORD error = 0;
    if (!owner || !OpenClipboard(owner)) error = GetLastError();
    else {
        if (!EmptyClipboard() || !SetClipboardData(CF_UNICODETEXT, buffer)) error = GetLastError();
        else buffer = NULL;
        CloseClipboard();
    }
    if (owner) DestroyWindow(owner);
    if (buffer) { GlobalFree(buffer); return error ? (long)error : ERROR_ACCESS_DENIED; }
    return 0;
}

int hound_close_console(void) {
    HWND window = GetConsoleWindow();
    /* ConPTY's compatibility handle is invisible and cannot close its tab. */
    return window && IsWindowVisible(window) && PostMessageW(window, WM_CLOSE, 0, 0);
}

long hound_assoc_target(const wchar_t *id, int app_id, wchar_t *out, unsigned long length) {
    return AssocQueryStringW(ASSOCF_INIT_FIXED_PROGID | ASSOCF_INIT_FOR_FILE |
        ASSOCF_INIT_IGNOREUNKNOWN | ASSOCF_NOFIXUPS,
        app_id ? ASSOCSTR_APPID : ASSOCSTR_EXECUTABLE, id, NULL, out, &length);
}

long hound_activate_document(const wchar_t *id, const wchar_t *path) {
    static const CLSID manager_clsid = {0x45BA127D, 0x10A8, 0x46EA, {0x8A,0xB7,0x56,0xEA,0x90,0x78,0x94,0x3C}};
    static const IID manager_iid = {0x2e941141, 0x7f97, 0x4756, {0xba,0x1d,0x9d,0xec,0xde,0x89,0x4a,0x3d}};
    static const IID array_iid = {0xb63ea76d, 0x1f85, 0x456f, {0xa1,0x9c,0x48,0x15,0x9e,0xfa,0x85,0x8b}};
    HRESULT initialized = CoInitializeEx(NULL, COINIT_APARTMENTTHREADED);
    if (FAILED(initialized)) return initialized;
    PIDLIST_ABSOLUTE item = NULL;
    IShellItemArray *files = NULL;
    IApplicationActivationManager *manager = NULL;
    HRESULT result = SHParseDisplayName(path, NULL, &item, 0, NULL);
    if (SUCCEEDED(result)) {
        PCIDLIST_ABSOLUTE items[] = { item };
        result = SHCreateShellItemArrayFromIDLists(1, items, &files);
    }
    if (SUCCEEDED(result)) result = CoCreateInstance(&manager_clsid, NULL, CLSCTX_LOCAL_SERVER, &manager_iid, (void **)&manager);
    if (SUCCEEDED(result)) {
        DWORD pid;
        result = IApplicationActivationManager_ActivateForFile(manager, id, files, L"open", &pid);
    }
    if (manager) IApplicationActivationManager_Release(manager);
    if (files) IShellItemArray_Release(files);
    CoTaskMemFree((void *)item);
    CoUninitialize();
    return result;
}
#else
#include <stdint.h>
uint32_t hound_drives(void) { return 0; }
int32_t hound_copy_path(const uint16_t *text) { (void)text; return 1; }
int32_t hound_close_console(void) { return 0; }
int32_t hound_assoc_target(const uint16_t *id, int32_t app_id, uint16_t *out, uint32_t length) {
    (void)id; (void)app_id; (void)out; (void)length; return -1;
}
int32_t hound_activate_document(const uint16_t *id, const uint16_t *path) {
    (void)id; (void)path; return -1;
}
#endif
