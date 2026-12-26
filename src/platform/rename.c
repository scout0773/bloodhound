#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <errno.h>
#if defined(_WIN32)
#include <windows.h>
#include <stdlib.h>

static wchar_t *hound_wide_path(const char *path) {
    int count = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, path, -1, NULL, 0);
    if (!count) { errno = EINVAL; return NULL; }
    wchar_t *wide = malloc((size_t)count * sizeof(*wide));
    if (!wide) { errno = ENOMEM; return NULL; }
    if (MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, path, -1, wide, count)) return wide;
    free(wide);
    errno = EINVAL;
    return NULL;
}
#elif defined(__linux__)
#include <fcntl.h>
#include <stdio.h>
#elif defined(__APPLE__)
#include <stdio.h>
#endif

/* Never fall back to check-then-rename: another process could claim the name. */
int hound_rename_new(const char *source, const char *target) {
#if defined(_WIN32)
    wchar_t *from = hound_wide_path(source);
    if (!from) return -1;
    wchar_t *to = hound_wide_path(target);
    if (!to) { free(from); return -1; }
    BOOL moved = MoveFileExW(from, to, 0);
    DWORD error = GetLastError();
    free(to);
    free(from);
    if (moved) return 0;
    switch (error) {
        case ERROR_ALREADY_EXISTS: case ERROR_FILE_EXISTS: errno = EEXIST; break;
        case ERROR_PATH_NOT_FOUND: case ERROR_FILE_NOT_FOUND: errno = ENOENT; break;
        case ERROR_ACCESS_DENIED: case ERROR_SHARING_VIOLATION: errno = EACCES; break;
        case ERROR_NOT_SAME_DEVICE: errno = EXDEV; break;
        default: errno = EINVAL; break;
    }
    return -1;
#elif defined(__linux__)
    return renameat2(AT_FDCWD, source, AT_FDCWD, target, RENAME_NOREPLACE);
#elif defined(__APPLE__)
    return renamex_np(source, target, RENAME_EXCL);
#else
    errno = ENOSYS;
    return -1;
#endif
}
