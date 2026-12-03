// iw_menu.mm
#include "iw_core.h"

static UIColor* BG(void)    { return [UIColor colorWithRed:0.043 green:0.043 blue:0.051 alpha:0.97]; }
static UIColor* PANEL(void) { return [UIColor colorWithRed:0.063 green:0.063 blue:0.075 alpha:1.0]; }
static UIColor* ACC(void)   { return [UIColor colorWithRed:0.66 green:0.78 blue:0.75 alpha:1.0]; }
static UIColor* DIM(void)   { return [UIColor colorWithWhite:0.55 alpha:1.0]; }

@interface IWCheck : UIControl
@property (nonatomic, assign) bool* bind;
@property (nonatomic, strong) UILabel* lab;
@end
@implementation IWCheck
- (instancetype)initWithTitle:(NSString*)t bind:(bool*)b {
    self = [super initWithFrame:CGRectMake(0,0,0,34)];
    if (!self) return nil;
    _bind = b;
    _lab = [UILabel new];
    _lab.text = t; _lab.font = [UIFont boldSystemFontOfSize:15];
    _lab.textColor = *b ? [UIColor whiteColor] : DIM();
    _lab.frame = CGRectMake(34, 0, 260, 34);
    [self addSubview:_lab];
    [self addTarget:self action:@selector(tap) forControlEvents:UIControlEventTouchDown];
    return self;
}
- (void)tap { *_bind = !*_bind; [self setNeedsDisplay]; }
- (void)drawRect:(CGRect)r {
    CGContextRef c = UIGraphicsGetCurrentContext();
    UIBezierPath* box = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(6,9,16,16) cornerRadius:3];
    if (*_bind) {
        [ACC() setFill]; [box fill];
        CGContextSetStrokeColorWithColor(c, [UIColor blackColor].CGColor);
        CGContextSetLineWidth(c, 2);
        CGContextMoveToPoint(c, 10, 17); CGContextAddLineToPoint(c, 13.5, 21);
        CGContextAddLineToPoint(c, 19, 13); CGContextStrokePath(c);
        _lab.textColor = [UIColor whiteColor];
    } else {
        [[UIColor colorWithWhite:0.16 alpha:1] setFill]; [box fill];
        _lab.textColor = DIM();
    }
}
@end

@interface IWSlide : UIControl
@property (nonatomic, assign) float* bind;
@property (nonatomic, assign) float mn, mx;
@property (nonatomic, strong) UILabel* lab;
@property (nonatomic, copy) NSString* title;
@property (nonatomic, copy) NSString* (*fmt)(float);
@end
@implementation IWSlide
- (instancetype)initWithTitle:(NSString*)t bind:(float*)b mn:(float)mn mx:(float)mx {
    self = [super initWithFrame:CGRectMake(0,0,0,44)];
    if (!self) return nil;
    _bind=b; _mn=mn; _mx=mx; _title=t;
    _lab = [UILabel new];
    _lab.font = [UIFont boldSystemFontOfSize:14];
    _lab.textColor = DIM();
    _lab.frame = CGRectMake(6, 0, 300, 20);
    [self addSubview:_lab];
    return self;
}
- (void)updateLab {
    [self setNeedsDisplay];
    NSString* v;
    if (_mx <= 1.01f) v = [NSString stringWithFormat:@"%.0f%%", *_bind];
    else if (_mx <= 20.f) v = [NSString stringWithFormat:@"%.1f", *_bind];
    else v = [NSString stringWithFormat:@"%.0f", *_bind];
    _lab.text = [NSString stringWithFormat:@"%@ | %@", _title, v];
}
- (BOOL)beginTrackingWithTouch:(UITouch*)t withEvent:(UIEvent*)e { [self move:t]; return YES; }
- (BOOL)continueTrackingWithTouch:(UITouch*)t withEvent:(UIEvent*)e { [self move:t]; return YES; }
- (void)move:(UITouch*)t {
    CGFloat x = [t locationInView:self].x - 6;
    CGFloat w = self.bounds.size.width - 12;
    float f = (float)fminf(fmaxf(x / w, 0), 1);
    *_bind = _mn + f * (_mx - _mn);
    [self updateLab];
}
- (void)drawRect:(CGRect)r {
    CGFloat w = self.bounds.size.width - 12;
    UIBezierPath* tr = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(6, 28, w, 10) cornerRadius:5];
    [[UIColor colorWithWhite:0.10 alpha:1] setFill]; [tr fill];
    float f = (*_bind - _mn) / (_mx - _mn);
    UIBezierPath* fl = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(6, 28, w*f, 10) cornerRadius:5];
    [ACC() setFill]; [fl fill];
    CGContextRef c = UIGraphicsGetCurrentContext();
    CGContextSetFillColorWithColor(c, [ACC() CGColor]);
    CGContextFillEllipseInRect(c, CGRectMake(6 + w*f - 7, 26, 14, 14));
}
@end

@interface IWCycle : UIControl
@property (nonatomic, assign) int* bind;
@property (nonatomic, strong) NSArray* opts;
@property (nonatomic, strong) UILabel* lab;
@property (nonatomic, strong) UILabel* val;
@end
@implementation IWCycle
- (instancetype)initWithTitle:(NSString*)t bind:(int*)b opts:(NSArray*)o {
    self = [super initWithFrame:CGRectMake(0,0,0,40)];
    if (!self) return nil;
    _bind=b; _opts=o;
    _lab = [UILabel new]; _lab.text = t;
    _lab.font = [UIFont boldSystemFontOfSize:14]; _lab.textColor = DIM();
    _lab.frame = CGRectMake(6, 0, 140, 40);
    _val = [UILabel new];
    _val.font = [UIFont boldSystemFontOfSize:14]; _val.textColor = [UIColor whiteColor];
    _val.backgroundColor = [UIColor colorWithWhite:0.09 alpha:1];
    _val.textAlignment = NSTextAlignmentCenter;
    _val.frame = CGRectMake(150, 6, 150, 28);
    _val.layer.cornerRadius = 4; _val.layer.masksToBounds = YES;
    [self addSubview:_lab]; [self addSubview:_val];
    [self addTarget:self action:@selector(tap) forControlEvents:UIControlEventTouchDown];
    [self refresh];
    return self;
}
- (void)tap { *_bind = (*_bind + 1) % (int)_opts.count; [self refresh]; }
- (void)refresh { _val.text = [NSString stringWithFormat:@"%@  ≡", _opts[*_bind]]; [self setNeedsDisplay]; }
@end

@interface IWMenu : NSObject
@property (nonatomic, strong) UIWindow* win;
@property (nonatomic, strong) UIWindow* ball;
@property (nonatomic, strong) UIView* panel;
@property (nonatomic, strong) UIView* content;
@property (nonatomic, assign) int tab;
@end

@implementation IWMenu
+ (IWMenu*)shared { static IWMenu* s; static dispatch_once_t t;
    dispatch_once(&t, ^{ s = [IWMenu new]; }); return s; }

- (void)start {
    CGRect b = [UIScreen mainScreen].bounds;

    self.ball = [[UIWindow alloc] initWithFrame:CGRectMake(b.size.width - 54, b.size.height/2, 44, 44)];
    self.ball.windowLevel = UIWindowLevelAlert + 2;
    self.ball.backgroundColor = [UIColor clearColor];
    UIButton* bb = [UIButton buttonWithType:UIButtonTypeSystem];
    bb.frame = self.ball.bounds;
    bb.backgroundColor = [ACC() colorWithAlphaComponent:0.85];
    bb.layer.cornerRadius = 22;
    [bb setTitle:@"iw" forState:UIControlStateNormal];
    [bb setTitleColor:[UIColor blackColor] forState:UIControlStateNormal];
    bb.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    [bb addTarget:self action:@selector(toggle) forControlEvents:UIControlEventTouchDown];
    [self.ball addSubview:bb];
    [self.ball makeKeyAndVisible];

    self.win = [[UIWindow alloc] initWithFrame:b];
    self.win.windowLevel = UIWindowLevelAlert + 1;
    self.win.backgroundColor = [UIColor clearColor];
    self.win.rootViewController = [UIViewController new];
    self.win.hidden = YES;

    self.panel = [[UIView alloc] initWithFrame:CGRectMake(20, 60, b.size.width - 40, b.size.height - 160)];
    self.panel.backgroundColor = BG();
    self.panel.layer.cornerRadius = 10;
    self.panel.layer.borderWidth = 1;
    self.panel.layer.borderColor = [UIColor colorWithWhite:0.16 alpha:1].CGColor;
    [self.win.rootViewController.view addSubview:self.panel];

    UIView* side = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 110, self.panel.bounds.size.height)];
    side.backgroundColor = [UIColor colorWithWhite:0.03 alpha:1];
    side.layer.cornerRadius = 10;
    [self.panel addSubview:side];

    UILabel* brand = [UILabel new];
    brand.numberOfLines = 2;
    brand.attributedText = [[NSAttributedString alloc] initWithString:@"ildar\nware"
        attributes:@{ NSFontAttributeName: [UIFont boldSystemFontOfSize:26],
                      NSForegroundColorAttributeName: ACC() }];
    brand.frame = CGRectMake(14, 18, 90, 70);
    [side addSubview:brand];

    NSArray* tabs = @[ @"ragebot", @"legitbot", @"players", @"gameplay" ];
    CGFloat y = 110;
    for (int i = 0; i < 4; i++) {
        UIButton* tb = [UIButton buttonWithType:UIButtonTypeSystem];
        tb.tag = i;
        tb.frame = CGRectMake(10, y, 92, 30);
        [tb setTitle:tabs[i] forState:UIControlStateNormal];
        [tb setTitleColor:DIM() forState:UIControlStateNormal];
        tb.titleLabel.font = [UIFont boldSystemFontOfSize:15];
        tb.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        [tb addTarget:self action:@selector(tab:) forControlEvents:UIControlEventTouchDown];
        [side addSubview:tb];
        y += 32;
    }

    self.content = [[UIView alloc] initWithFrame:CGRectMake(120, 10,
        self.panel.bounds.size.width - 130, self.panel.bounds.size.height - 20)];
    [self.panel addSubview:self.content];

    [self buildTab:0];
    [self.win makeKeyAndVisible];
    self.win.hidden = YES;
}

- (void)toggle { iw::g.menuOpen = !iw::g.menuOpen; self.win.hidden = !iw::g.menuOpen; }
- (void)tab:(UIButton*)b { [self buildTab:(int)b.tag]; }

- (void)buildTab:(int)t {
    self.tab = t;
    for (UIView* v in [self.content.subviews copy]) [v removeFromSuperview];
    CGFloat y = 4;
    using namespace iw;

    auto check = [&](NSString* title, bool* bind) {
        IWCheck* c = [[IWCheck alloc] initWithTitle:title bind:bind];
        c.frame = CGRectMake(0, y, self.content.bounds.size.width, 34);
        [self.content addSubview:c]; y += 36;
    };
    auto slide = [&](NSString* title, float* bind, float mn, float mx) {
        IWSlide* s = [[IWSlide alloc] initWithTitle:title bind:bind mn:mn mx:mx];
        s.frame = CGRectMake(0, y, self.content.bounds.size.width - 10, 44);
        [s updateLab];
        [self.content addSubview:s]; y += 46;
    };
    auto cycle = [&](NSString* title, int* bind, NSArray* opts) {
        IWCycle* c = [[IWCycle alloc] initWithTitle:title bind:bind opts:opts];
        c.frame = CGRectMake(0, y, self.content.bounds.size.width - 10, 40);
        [self.content addSubview:c]; y += 42;
    };
    auto header = [&](NSString* title) {
        UILabel* h = [UILabel new];
        h.text = title; h.font = [UIFont boldSystemFontOfSize:16];
        h.textColor = ACC(); h.frame = CGRectMake(4, y, 200, 24);
        [self.content addSubview:h]; y += 28;
    };

    if (t == 0) {
        header(@"ragebot");
        check(@"silent aim",      &g.rage.silentAim);
        slide(@"hitchance",       &g.rage.hitchance, 0.f, 100.f);
        cycle(@"hitbox",          (int*)&g.rage.hitbox, @[@"head", @"neck", @"body"]);
        check(@"visible only",    &g.rage.visibleCheck);
        slide(@"max distance",    &g.rage.maxDistance, 50.f, 800.f);
    } else if (t == 1) {
        header(@"legitbot");
        check(@"aimbot",          &g.legit.enabled);
        cycle(@"hitbox",          (int*)&g.legit.hitbox, @[@"head", @"neck", @"body"]);
        slide(@"fov",             &g.legit.fov, 1.f, 20.f);
        slide(@"smooth",          &g.legit.smooth, 1.f, 12.f);
        check(@"visible only",    &g.legit.visibleOnly);
    } else if (t == 2) {
        header(@"players");
        check(@"esp boxes",       &g.visual.boxes);
        check(@"skeletons",       &g.visual.skeletons);
        check(@"tracers",         &g.visual.tracers);
        check(@"hp bar",          &g.visual.hp);
        check(@"name",            &g.visual.names);
        check(@"china hat",       &g.visual.chinaHat);
        check(@"show fov",        &g.visual.showFov);
    } else {
        header(@"gameplay");
        check(@"speed hack",      &g.misc.speedHack);
        slide(@"speed mult",      &g.misc.speedMult, 1.0f, 2.0f);
        check(@"auto pickup",     &g.misc.autoPickup);
        check(@"anti ban",        &g.misc.antiBan);
    }
}
@end

void iw_menu_start() { [IWMenu shared]; [[IWMenu shared] start]; }
