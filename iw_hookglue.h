// iw_hookglue.h
#pragma once
#if IW_SIDELOAD
#include <dobby.h>
#define MSHookFunction(a, b, c) DobbyHook((void*)(a), (void*)(b), (void**)(c))
#else
#import <substrate/MobileSubstrate.h>
#endif
