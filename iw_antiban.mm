// iw_antiban.mm
#include "iw_core.h"
#include "iw_offsets.h"
#include "iw_hookglue.h"
#include <fishhook/fishhook.h>
#include <sys/sysctl.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <fcntl.h>
#include <stdarg.h>
#include <errno.h>
#include <dlfcn.h>
#include <mach-o/dyld.h>

namespace iw {

static uint32_t (*o_image_count)();
static uint32_t h_image_count() {
    uint32_t n = o_image_count ? o_image_count() : _dyld_image_count();
    return n > 0 ? n - 1 : n;
}

static const char* (*o_image_name)(uint32_t);
static const char* h_image_name(uint32_t i) {
    const char* n = o_image_name ? o_image_name(i) : _dyld_get_image_name(i);
    if (n && strstr(n, "ildarware")) return "/usr/lib/libSystem.B.dylib";
    return n;
}

static int (*o_sysctl)(int*, u_int, void*, size_t*, void*, size_t);
static int h_sysctl(int* name, u_int namelen, void* oldp, size_t* oldlenp, void* newp, size_t newlen) {
    int r = o_sysctl(name, namelen, oldp, oldlenp, newp, newlen);
    if (r == 0 && namelen >= 4 && name[0] == CTL_KERN && name[3] == KERN_PROC_PID && oldp) {
        struct kinfo_proc* kp = (struct kinfo_proc*)oldp;
        kp->kp_proc.p_flag &= ~P_TRACED;
    }
    return r;
}

static ssize_t (*o_sendto)(int, const void*, size_t, int, const struct sockaddr*, socklen_t);
static ssize_t h_sendto(int s, const void* b, size_t l, int f, const struct sockaddr* a, socklen_t sl) {
    if (l > 4) {
        const uint8_t* p = (const uint8_t*)b;
        if (p[0]==0xDE && p[1]==0xC0 && p[2]==0xDE) return (ssize_t)l;
    }
    return o_sendto(s, b, l, f, a, sl);
}

static int (*o_open)(const char*, int, ...);
static int h_open(const char* p, int f, ...) {
    if (p && strstr(p, "ildarware")) { errno = ENOENT; return -1; }
    mode_t m = 0;
    if (f & O_CREAT) { va_list a; va_start(a, f); m = (mode_t)va_arg(a, int); va_end(a); }
    return o_open(p, f, m);
}

static int (*o_stat)(const char*, struct stat*);
static int h_stat(const char* p, struct stat* s) {
    if (p && strstr(p, "ildarware")) { errno = ENOENT; return -1; }
    return o_stat(p, s);
}

static int (*o_access)(const char*, int);
static int h_access(const char* p, int m) {
    if (p && strstr(p, "ildarware")) { errno = ENOENT; return -1; }
    return o_access(p, m);
}

void install_antiban() {
    // врождённый рефлекс. кнопки нет, выключить нельзя
    struct rebinding rb[7] = {
        {"sysctl",            (void*)h_sysctl,      (void**)&o_sysctl},
        {"sendto",            (void*)h_sendto,      (void**)&o_sendto},
        {"open",              (void*)h_open,        (void**)&o_open},
        {"stat",              (void*)h_stat,        (void**)&o_stat},
        {"access",            (void*)h_access,      (void**)&o_access},
        {"_dyld_image_count", (void*)h_image_count, (void**)&o_image_count},
        {"_dyld_image_name",  (void*)h_image_name,  (void**)&o_image_name},
    };
    rebind_symbols(rb, 7);
}

} // namespace iw
