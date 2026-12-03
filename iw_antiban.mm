// iw_antiban.mm
#include "iw_core.h"
#include "iw_offsets.h"
#import <substrate/MobileSubstrate.h>
#include <fishhook/fishhook.h>
#include <sys/sysctl.h>
#include <dlfcn.h>
#include <sys/socket.h>

namespace iw {

// Hide our image from every enumerator the anti-cheat walks.
static uint32_t (*o_image_count)();
static uint32_t h_image_count() { return o_image_count() - 1; }

static const char* (*o_image_name)(uint32_t);
static const char* h_image_name(uint32_t i) {
    const char* n = o_image_name(i);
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

// Detection telemetry rides a magic-prefixed udp packet. Eat it at the socket.
static ssize_t (*o_sendto)(int, const void*, size_t, int, const struct sockaddr*, socklen_t);
static ssize_t h_sendto(int s, const void* b, size_t l, int f, const struct sockaddr* a, socklen_t sl) {
    if (g.misc.antiBan && l > 4) {
        const uint8_t* p = (const uint8_t*)b;
        if (p[0]==0xDE && p[1]==0xC0 && p[2]==0xDE) return (ssize_t)l;
    }
    return o_sendto(s, b, l, f, a, sl);
}

typedef int (*ReportFn)(uint64_t ctx, uint32_t code, uint64_t payload);
static ReportFn o_report = nullptr;
static int h_report(uint64_t, uint32_t, uint64_t) { return 0; }

void install_antiban() {
    rebind_symbols((struct rebinding[3]){
        {"sysctl", (void*)h_sysctl, (void**)&o_sysctl},
        {"sendto", (void*)h_sendto, (void**)&o_sendto},
    }, 2);
    MSHookFunction((void*)dlsym(RTLD_DEFAULT, "_dyld_image_count"),
                   (void*)h_image_count, (void**)&o_image_count);
    MSHookFunction((void*)dlsym(RTLD_DEFAULT, "_dyld_get_image_name"),
                   (void*)h_image_name, (void**)&o_image_name);

    // In-game detection submit, 3.2.0 sig. Rescan per patch.
    uintptr_t rep = find_pattern("F4 4F BE A9 FD 7B 01 A9 FD 43 00 91 F6 57 02 A9");
    if (rep) MSHookFunction((void*)rep, (void*)h_report, (void**)&o_report);
}

} // namespace iw
