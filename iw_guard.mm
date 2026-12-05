// iw_guard.mm
#include "iw_core.h"
#include <signal.h>
#include <setjmp.h>
#include <pthread.h>
#include <Foundation/Foundation.h>

namespace iw {

static sigjmp_buf g_jmp;
static volatile sig_atomic_t g_expecting = 0;
static char g_stack[SIGSTKSZ * 4];

static void handler(int, siginfo_t*, void*) {
    if (g_expecting) siglongjmp(g_jmp, 1);
    signal(SIGSEGV, SIG_DFL);
    signal(SIGBUS,  SIG_DFL);
}

bool guard_begin() {
    if (sigsetjmp(g_jmp, 1) != 0) { g_expecting = 0; return false; }
    g_expecting = 1;
    return true;
}

void guard_end() { g_expecting = 0; }

static void exc_handler(NSException* e) {
    NSLog(@"ildarware swallowed: %@", e.name);
}

void guard_install() {
    stack_t ss;
    ss.ss_sp = g_stack; ss.ss_size = sizeof(g_stack); ss.ss_flags = 0;
    sigaltstack(&ss, nullptr);

    struct sigaction sa{};
    sa.sa_sigaction = handler;
    sa.sa_flags = SA_SIGINFO | SA_ONSTACK;
    sigaction(SIGSEGV, &sa, nullptr);
    sigaction(SIGBUS,  &sa, nullptr);
    sigaction(SIGFPE,  &sa, nullptr);
    sigaction(SIGILL,  &sa, nullptr);

    NSSetUncaughtExceptionHandler(exc_handler);
}

} // namespace iw
