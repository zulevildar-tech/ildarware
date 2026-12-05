// iw_hookglue.h
#pragma once
// Sideload-safe mode: zero inline code patching.
// AMFI SIGKILLs any runtime __TEXT write on non-jailbroken iOS.
// Only fishhook GOT rebinds and heap data writes survive.
#define MSHookFunction(a, b, c) ((void)0)
