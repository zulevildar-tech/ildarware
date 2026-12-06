// iw_spoof.mm
#include "iw_core.h"
#include <objc/runtime.h>
#include <Foundation/Foundation.h>
#include <UIKit/UIKit.h>

static NSUUID* g_fake = nil;

static NSUUID* fake_uuid() {
    static dispatch_once_t t;
    dispatch_once(&t, ^{
        NSArray* dirs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectoryDomainMask, NSUserDomainMask, YES);
        NSString* path = [[dirs firstObject] stringByAppendingPathComponent:@".iw_id"];
        NSString* s = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil];
        if (s) g_fake = [[NSUUID alloc] initWithUUIDString:s];
        if (!g_fake) {
            g_fake = [NSUUID UUID];
            [g_fake.UUIDString writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:nil];
        }
    });
    return g_fake;
}

static NSUUID* h_idfv(id, SEL) { return fake_uuid(); }
static NSUUID* h_idfa(id, SEL) { return fake_uuid(); }

void iw_spoof_install() {
    Method m = class_getInstanceMethod([UIDevice class], @selector(identifierForVendor));
    if (m) method_setImplementation(m, (IMP)h_idfv);
    Class a = NSClassFromString(@"ASIdentifierManager");
    if (a) {
        Method am = class_getInstanceMethod(a, NSSelectorFromString(@"advertisingIdentifier"));
        if (am) method_setImplementation(am, (IMP)h_idfa);
    }
}
