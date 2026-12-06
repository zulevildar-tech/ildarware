// iw_antiban.mm
#include "iw_core.h"
#include "iw_offsets.h"
#include "iw_hookglue.h"
#include <fishhook/fishhook.h>
#include <sys/sysctl.h>
#include <sys/socket.h>

namespace iw {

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

void install_antiban() {
    // только две нитки GOT. меньше правок чужих таблиц — меньше след
    struct rebinding rb[2] = {
        {"sysctl", (void*)h_sysctl, (void**)&o_sysctl},
        {"sendto", (void*)h_sendto, (void**)&o_sendto},
    };
    rebind_symbols(rb, 2);
}

} // namespace iw
