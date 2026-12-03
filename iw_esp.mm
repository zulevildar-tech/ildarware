// iw_esp.mm
#include "iw_core.h"
#include "iw_offsets.h"

static UIColor* ACCENT(void) { return [UIColor colorWithRed:0.66 green:0.78 blue:0.75 alpha:1.0]; }

@interface IWESPView : UIView
@end

@implementation IWESPView
- (void)drawRect:(CGRect)r {
    CGContextRef c = UIGraphicsGetCurrentContext();
    if (!c) return;
    CGContextClearRect(c, r);
    using namespace iw;

    if (g.visual.showFov && g.legit.enabled) {
        float rad = g.legit.fov / 90.f * (g_screenH * 0.5f);
        CGContextSetStrokeColorWithColor(c, [ACCENT() colorWithAlphaComponent:0.35].CGColor);
        CGContextSetLineWidth(c, 1.f);
        CGContextStrokeEllipseInRect(c, CGRectMake(g_screenW/2 - rad, g_screenH/2 - rad, rad*2, rad*2));
    }

    for (auto& p : g_cache) {
        if (p.team == g_localTeam) continue;
        Vec2 head, feet;
        Vec3 top = p.boneOk[B_HEAD] ? p.bones[B_HEAD] + Vec3{0,0,12} : p.pos + Vec3{0,0,180};
        Vec3 bot = p.pos;
        if (!w2s(g_view, top, head) || !w2s(g_view, bot, feet)) continue;

        float h = feet.y - head.y;
        if (h < 8.f || h > g_screenH * 2.f) continue;
        float w = h * 0.38f;
        CGRect box = CGRectMake(head.x - w/2, head.y, w, h);
        UIColor* col = p.visible ? ACCENT() : [UIColor colorWithWhite:0.55 alpha:1.0];

        if (g.visual.tracers) {
            CGContextSetStrokeColorWithColor(c, [col colorWithAlphaComponent:0.7].CGColor);
            CGContextSetLineWidth(c, 1.f);
            CGContextMoveToPoint(c, g_screenW/2, g_screenH);
            CGContextAddLineToPoint(c, box.origin.x + w/2, box.origin.y + h);
            CGContextStrokePath(c);
        }

        if (g.visual.boxes) {
            CGContextSetStrokeColorWithColor(c, col.CGColor);
            CGContextSetLineWidth(c, 1.4f);
            float cl = w * 0.28f, ch = h * 0.16f;
            CGPoint cs[4] = { box.origin,
                {box.origin.x + w, box.origin.y},
                {box.origin.x, box.origin.y + h},
                {box.origin.x + w, box.origin.y + h} };
            CGFloat dx[4] = { 1, -1, 1, -1 };
            CGFloat dy[4] = { 1, 1, -1, -1 };
            for (int i = 0; i < 4; i++) {
                CGContextMoveToPoint(c, cs[i].x, cs[i].y);
                CGContextAddLineToPoint(c, cs[i].x + dx[i]*cl, cs[i].y);
                CGContextMoveToPoint(c, cs[i].x, cs[i].y);
                CGContextAddLineToPoint(c, cs[i].x, cs[i].y + dy[i]*ch);
            }
            CGContextStrokePath(c);
        }

        if (g.visual.hp) {
            float bh = h * (p.hp / 100.f);
            UIColor* hc = [UIColor colorWithHue:(p.hp/100.f)*0.33f saturation:0.85 brightness:0.9 alpha:1];
            CGContextSetFillColorWithColor(c, [UIColor colorWithWhite:0.1 alpha:0.8].CGColor);
            CGContextFillRect(c, CGRectMake(box.origin.x - 5, box.origin.y, 3, h));
            CGContextSetFillColorWithColor(c, hc.CGColor);
            CGContextFillRect(c, CGRectMake(box.origin.x - 5, box.origin.y + h - bh, 3, bh));
        }

        if (g.visual.skeletons) {
            static const int pairs[][2] = {
                {B_HEAD,B_NECK},{B_NECK,B_CHEST},{B_CHEST,B_PELVIS},
                {B_NECK,B_LSHO},{B_LSHO,B_LELB},{B_LELB,B_LHAND},
                {B_NECK,B_RSHO},{B_RSHO,B_RELB},{B_RELB,B_RHAND},
                {B_PELVIS,B_LTHIGH},{B_LTHIGH,B_LKNEE},{B_LKNEE,B_LFOOT},
                {B_PELVIS,B_RTHIGH},{B_RTHIGH,B_RKNEE},{B_RKNEE,B_RFOOT}
            };
            CGContextSetStrokeColorWithColor(c, [col colorWithAlphaComponent:0.9].CGColor);
            CGContextSetLineWidth(c, 1.2f);
            for (auto& pr : pairs) {
                if (!p.boneOk[pr[0]] || !p.boneOk[pr[1]]) continue;
                Vec2 a, b;
                if (!w2s(g_view, p.bones[pr[0]], a) || !w2s(g_view, p.bones[pr[1]], b)) continue;
                CGContextMoveToPoint(c, a.x, a.y);
                CGContextAddLineToPoint(c, b.x, b.y);
            }
            CGContextStrokePath(c);
        }

        if (g.visual.chinaHat && p.boneOk[B_HEAD]) {
            Vec2 hd;
            if (w2s(g_view, p.bones[B_HEAD], hd)) {
                float hw = w * 0.42f;
                CGContextSetFillColorWithColor(c, [ACCENT() colorWithAlphaComponent:0.55].CGColor);
                CGContextMoveToPoint(c, hd.x, hd.y - h*0.10f);
                CGContextAddLineToPoint(c, hd.x - hw, hd.y);
                CGContextAddLineToPoint(c, hd.x + hw, hd.y);
                CGContextClosePath(c);
                CGContextFillPath(c);
                CGContextFillEllipseInRect(c, CGRectMake(hd.x - hw, hd.y - 2, hw*2, 5));
            }
        }

        if (g.visual.names && !p.name.empty()) {
            NSString* ns = [NSString stringWithUTF8String:p.name.c_str()];
            NSDictionary* at = @{ NSFontAttributeName: [UIFont boldSystemFontOfSize:11],
                                  NSForegroundColorAttributeName: [UIColor whiteColor] };
            CGSize ts = [ns sizeWithAttributes:at];
            [ns drawAtPoint:CGPointMake(box.origin.x + w/2 - ts.width/2, box.origin.y - 14)
             withAttributes:at];
        }
    }
}
@end

@interface IWESPDriver : NSObject
@property (nonatomic, strong) UIWindow* win;
@property (nonatomic, strong) IWESPView* view;
@property (nonatomic, strong) CADisplayLink* link;
@end

@implementation IWESPDriver
+ (IWESPDriver*)shared { static IWESPDriver* s; static dispatch_once_t t;
    dispatch_once(&t, ^{ s = [IWESPDriver new]; }); return s; }
- (void)start {
    CGRect b = [UIScreen mainScreen].bounds;
    iw::g_screenW = b.size.width; iw::g_screenH = b.size.height;
    self.win = [[UIWindow alloc] initWithFrame:b];
    self.win.windowLevel = UIWindowLevelStatusBar + 1;
    self.win.backgroundColor = [UIColor clearColor];
    self.win.userInteractionEnabled = NO;
    self.view = [[IWESPView alloc] initWithFrame:b];
    self.view.backgroundColor = [UIColor clearColor];
    self.win.rootViewController = [UIViewController new];
    [self.win.rootViewController.view addSubview:self.view];
    [self.win makeKeyAndVisible];
    self.link = [CADisplayLink displayLinkWithTarget:self selector:@selector(tick)];
    [self.link addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
}
- (void)tick { [self.view setNeedsDisplay]; }
@end

void iw_esp_start() { [IWESPDriver shared]; [[IWESPDriver shared] start]; }
