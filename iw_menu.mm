// iw_menu.mm
#include "iw_core.h"

static UIColor* BG(void)    { return [UIColor colorWithRed:0.043 green:0.043 blue:0.051 alpha:0.97]; }
static UIColor* ACC(void)   { return [UIColor colorWithRed:0.66 green:0.78 blue:0.75 alpha:1.0]; }
static UIColor* DIM(void)   { return [UIColor colorWithWhite:0.55 alpha:1.0]; }

// котозайчик: векторный, уши вниз как на фоте
@interface IWLogo : UIView
@end
@implementation IWLogo
- (void)drawRect:(CGRect)r {
    CGContextRef c = UIGraphicsGetCurrentContext();
    UIColor* fur = [UIColor colorWithRed:0.62 green:0.64 blue:0.68 alpha:1.0];
    CGFloat w = r.size.width, h = r.size.height;
    CGContextSetFillColorWithColor(c, fur.CGColor);
    // висячие уши
    CGContextFillEllipseInRect(c, CGRectMake(w*0.02, h*0.30, w*0.26, h*0.62));
    CGContextFillEllipseInRect(c, CGRectMake(w*0.72, h*0.30, w*0.26, h*0.62));
    // голова
    CGContextFillEllipseInRect(c, CGRectMake(w*0.16, h*0.10, w*0.68, h*0.62));
    // глаза
    CGContextSetFillColorWithColor(c, [UIColor blackColor].CGColor);
    CGContextFillEllipseInRect(c, CGRectMake(w*0.32, h*0.32, w*0.11, h*0.13));
    CGContextFillEllipseInRect(c, CGRectMake(w*0.57, h*0.32, w*0.11, h*0.13));
    // нос
    CGContextSetFillColorWithColor(c, [UIColor colorWithRed:0.85 green:0.55 blue:0.55 alpha:1].CGColor);
    CGContextMoveToPoint(c, w*0.46, h*0.50);
    CGContextAddLineToPoint(c, w*0.54, h*0.50);
    CGContextAddLineToPoint(c, w*0.50, h*0.56);
    CGContextClosePath(c); CGContextFillPath(c);
    // усы
    CGContextSetStrokeColorWithColor(c, [UIColor whiteColor].CGColor);
    CGContextSetLineWidth(c, 1.f);
    CGContextMoveToPoint(c, w*0.30, h*0.52); CGContextAddLineToPoint(c, w*0.10, h*0.48);
    CGContextMoveToPoint(c, w*0.30, h*0.56); CGContextAddLineToPoint(c, w*0.10, h*0.58);
    CGContextMoveToPoint(c, w*0.70, h*0.52); CGContextAddLineToPoint(c, w*0.90, h*0.48);
    CGContextMoveToPoint(c, w*0.70, h*0.56); CGContextAddLineToPoint(c, w*0.90, h*0.58);
    CGContextStrokePath(c);
}
@end

@interface IWCheck : UIControl
@property (nonatomic, assign) bool* bind;
@property (nonatomic, strong) UILabel* lab;
@end
@implementation IWCheck
- (instancetype)initWithTitle:(NSString*)t bind:(bool*)b {
    self = [super initWithFrame:CGRectMake(0,0,0,40)];
    if (!self) return nil;
    _bind = b;
    _lab = [UILabel new];
    _lab.text = t; _lab.font = [UIFont boldSystemFontOfSize:16];
    _lab.textColor = *b ? [UIColor whiteColor] : DIM();
    _lab.frame = CGRectMake(40, 0, 300, 40);
    [self addSubview:_lab];
    [self addTarget:self action:@selector(tap) forControlEvents:UIControlEventTouchDown];
    return self;
}
- (void)tap {
    *_bind = !*_bind;
    if (iw::g.misc.autoSave) iw::config_save();
    [self setNeedsDisplay];
}
- (void)drawRect:(CGRect)r {
    CGContextRef c = UIGraphicsGetCurrentContext();
    UIBezierPath* box = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(8,11,18,18) cornerRadius:3];
    if (*_bind) {
        [ACC() setFill]; [box fill];
        CGContextSetStrokeColorWithColor(c, [UIColor blackColor].CGColor);
        CGContextSetLineWidth(c, 2);
        CGContextMoveToPoint(c, 12, 20); CGContextAddLineToPoint(c, 16, 24);
        CGContextAddLineToPoint(c, 22, 15); CGContextStrokePath(c);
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
@end
@implementation IWSlide
- (instancetype)initWithTitle:(NSString*)t bind:(float*)b mn:(float)mn mx:(float)mx {
    self = [super initWithFrame:CGRectMake(0,0,0,50)];
    if (!self) return nil;
    _bind=b; _mn=mn; _mx=mx; _title=t;
    _lab = [UILabel new];
    _lab.font = [UIFont boldSystemFontOfSize:15];
    _lab.textColor = DIM();
    _lab.frame = CGRectMake(8, 0, 340, 22);
    [self addSubview:_lab];
    [self addTarget:self action:@selector(slideEnd)
      forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside];
    return self;
}
- (void)slideEnd { if (iw::g.misc.autoSave) iw::config_save(); }
- (void)updateLab {
    [self setNeedsDisplay];
    NSString* v;
    if (_mx <= 1.01f) v = [NSString stringWithFormat:@"%.0f%%", *_bind];
    else if (_mx <= 20.f) v = [NSString stringWithFormat:@"%.1f", *_bind];
    else v = [NSString stringWithFormat:@"%.0f", *_bind];
    _lab.text = [NSString stringWithFormat:@"%@ | %@", _title, v];
}
- (BOOL)beginTrackingWithTouch:(UITouch*)t withEvent:(UIEvent*)e { [self slide:t]; return YES; }
- (BOOL)continueTrackingWithTouch:(UITouch*)t withEvent:(UIEvent*)e { [self slide:t]; return YES; }
- (void)slide:(UITouch*)t {
    CGFloat x = [t locationInView:self].x - 8;
    CGFloat w = self.bounds.size.width - 16;
    float f = (float)fminf(fmaxf(x / w, 0), 1);
    *_bind = _mn + f * (_mx - _mn);
    [self updateLab];
}
- (void)drawRect:(CGRect)r {
    CGFloat w = self.bounds.size.width - 16;
    UIBezierPath* tr = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(8, 32, w, 10) cornerRadius:5];
    [[UIColor colorWithWhite:0.10 alpha:1] setFill]; [tr fill];
    float f = (*_bind - _mn) / (_mx - _mn);
    UIBezierPath* fl = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(8, 32, w*f, 10) cornerRadius:5];
    [ACC() setFill]; [fl fill];
    CGContextRef c = UIGraphicsGetCurrentContext();
    CGContextSetFillColorWithColor(c, [ACC() CGColor]);
    CGContextFillEllipseInRect(c, CGRectMake(8 + w*f - 8, 30, 16, 16));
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
    self = [super initWithFrame:CGRectMake(0,0,0,44)];
    if (!self) return nil;
    _bind=b; _opts=o;
    _lab = [UILabel new]; _lab.text = t;
    _lab.font = [UIFont boldSystemFontOfSize:15]; _lab.textColor = DIM();
    _lab.frame = CGRectMake(8, 0, 160, 44);
    _val = [UILabel new];
    _val.font = [UIFont boldSystemFontOfSize:15]; _val.textColor = [UIColor whiteColor];
    _val.backgroundColor = [UIColor colorWithWhite:0.09 alpha:1];
    _val.textAlignment = NSTextAlignmentCenter;
    _val.frame = CGRectMake(170, 8, 170, 30);
    _val.layer.cornerRadius = 4; _val.layer.masksToBounds = YES;
    [self addSubview:_lab]; [self addSubview:_val];
    [self addTarget:self action:@selector(tap) forControlEvents:UIControlEventTouchDown];
    [self refresh];
    return self;
}
- (void)tap {
    *_bind = (*_bind + 1) % (int)_opts.count;
    if (iw::g.misc.autoSave) iw::config_save();
    [self refresh];
}
- (void)refresh { _val.text = [NSString stringWithFormat:@"%@  ≡", _opts[*_bind]]; }
@end

@interface IWButton : UIControl
@property (nonatomic, strong) UILabel* lab;
@property (nonatomic, copy) void (^act)(void);
@end
@implementation IWButton
- (instancetype)initWithTitle:(NSString*)t act:(void(^)(void))a {
    self = [super initWithFrame:CGRectMake(0,0,0,42)];
    if (!self) return nil;
    _act = a;
    _lab = [UILabel new]; _lab.text = t;
    _lab.font = [UIFont boldSystemFontOfSize:15];
    _lab.textColor = [UIColor blackColor];
    _lab.textAlignment = NSTextAlignmentCenter;
    _lab.frame = self.bounds;
    self.backgroundColor = ACC();
    self.layer.cornerRadius = 6;
    [self addSubview:_lab];
    [self addTarget:self action:@selector(tap) forControlEvents:UIControlEventTouchDown];
    return self;
}
- (void)tap { if (_act) _act(); }
@end

@interface IWMenu : NSObject
@property (nonatomic, strong) UIWindow* win;
@property (nonatomic, strong) UIWindow* ball;
@property (nonatomic, strong) UIView* panel;
@property (nonatomic, strong) UIScrollView* scroll;
@property (nonatomic, strong) UIView* content;
@end

@implementation IWMenu
+ (IWMenu*)shared { static IWMenu* s; static dispatch_once_t t;
    dispatch_once(&t, ^{ s = [IWMenu new]; }); return s; }

- (void)start {
    CGRect b = [UIScreen mainScreen].bounds;

    self.ball = [[UIWindow alloc] initWithFrame:CGRectMake(b.size.width - 58, b.size.height/2, 48, 48)];
    self.ball.windowLevel = UIWindowLevelAlert + 2;
    self.ball.backgroundColor = [UIColor clearColor];
    UIButton* bb = [UIButton buttonWithType:UIButtonTypeSystem];
    bb.frame = self.ball.bounds;
    bb.backgroundColor = [ACC() colorWithAlphaComponent:0.85];
    bb.layer.cornerRadius = 24;
    [bb setTitle:@"iw" forState:UIControlStateNormal];
    [bb setTitleColor:[UIColor blackColor] forState:UIControlStateNormal];
    bb.titleLabel.font = [UIFont boldSystemFontOfSize:17];
    [bb addTarget:self action:@selector(toggle) forControlEvents:UIControlEventTouchDown];
    [self.ball addSubview:bb];
    [self.ball makeKeyAndVisible];

    self.win = [[UIWindow alloc] initWithFrame:b];
    self.win.windowLevel = UIWindowLevelAlert + 1;
    self.win.backgroundColor = [UIColor clearColor];
    self.win.rootViewController = [UIViewController new];

    // меню во весь экран минус поля
    self.panel = [[UIView alloc] initWithFrame:CGRectMake(10, 30, b.size.width - 20, b.size.height - 60)];
    self.panel.backgroundColor = BG();
    self.panel.layer.cornerRadius = 12;
    self.panel.layer.borderWidth = 1;
    self.panel.layer.borderColor = [UIColor colorWithWhite:0.16 alpha:1].CGColor;
    [self.win.rootViewController.view addSubview:self.panel];

    // котозайчик водяным знаком по центру
    IWLogo* wm = [[IWLogo alloc] initWithFrame:CGRectMake(self.panel.bounds.size.width/2 - 110,
                                                          self.panel.bounds.size.height/2 - 110, 220, 220)];
    wm.alpha = 0.07;
    wm.userInteractionEnabled = NO;
    [self.panel addSubview:wm];

    UIView* side = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 120, self.panel.bounds.size.height)];
    side.backgroundColor = [UIColor colorWithWhite:0.03 alpha:1];
    side.layer.cornerRadius = 12;
    [self.panel addSubview:side];

    // лого котозайчика слева от имени
    IWLogo* logo = [[IWLogo alloc] initWithFrame:CGRectMake(10, 14, 40, 40)];
    [side addSubview:logo];
    UILabel* brand = [UILabel new];
    brand.numberOfLines = 2;
    brand.attributedText = [[NSAttributedString alloc] initWithString:@"ildar\nware"
        attributes:@{ NSFontAttributeName: [UIFont boldSystemFontOfSize:22],
                      NSForegroundColorAttributeName: ACC() }];
    brand.frame = CGRectMake(54, 14, 64, 56);
    [side addSubview:brand];

    NSArray* tabs = @[ @"ragebot", @"legitbot", @"players", @"gameplay" ];
    CGFloat y = 84;
    for (int i = 0; i < 4; i++) {
        UIButton* tb = [UIButton buttonWithType:UIButtonTypeSystem];
        tb.tag = i;
        tb.frame = CGRectMake(10, y, 102, 34);
        [tb setTitle:tabs[i] forState:UIControlStateNormal];
        [tb setTitleColor:DIM() forState:UIControlStateNormal];
        tb.titleLabel.font = [UIFont boldSystemFontOfSize:16];
        tb.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        [tb addTarget:self action:@selector(tab:) forControlEvents:UIControlEventTouchDown];
        [side addSubview:tb];
        y += 36;
    }

    self.scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(126, 6,
        self.panel.bounds.size.width - 134, self.panel.bounds.size.height - 12)];
    self.scroll.showsVerticalScrollIndicator = YES;
    [self.panel addSubview:self.scroll];
    self.content = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.scroll.bounds.size.width, 800)];
    [self.scroll addSubview:self.content];

    [self buildTab:0];
    self.win.hidden = YES;
    [self.win makeKeyAndVisible];
}

- (void)toggle { iw::g.menuOpen = !iw::g.menuOpen; self.win.hidden = !iw::g.menuOpen; }
- (void)tab:(UIButton*)b { [self buildTab:(int)b.tag]; }

- (void)buildTab:(int)t {
    for (UIView* v in [self.content.subviews copy]) [v removeFromSuperview];
    CGFloat y = 4;
    CGFloat W = self.content.bounds.size.width;
    using namespace iw;

    auto check = [&](NSString* title, bool* bind) {
        IWCheck* c = [[IWCheck alloc] initWithTitle:title bind:bind];
        c.frame = CGRectMake(0, y, W, 40);
        [self.content addSubview:c]; y += 42;
    };
    auto slide = [&](NSString* title, float* bind, float mn, float mx) {
        IWSlide* s = [[IWSlide alloc] initWithTitle:title bind:bind mn:mn mx:mx];
        s.frame = CGRectMake(0, y, W - 8, 50);
        [s updateLab];
        [self.content addSubview:s]; y += 52;
    };
    auto cycle = [&](NSString* title, int* bind, NSArray* opts) {
        IWCycle* c = [[IWCycle alloc] initWithTitle:title bind:bind opts:opts];
        c.frame = CGRectMake(0, y, W - 8, 44);
        [self.content addSubview:c]; y += 46;
    };
    auto header = [&](NSString* title) {
        UILabel* h = [UILabel new];
        h.text = title; h.font = [UIFont boldSystemFontOfSize:18];
        h.textColor = ACC(); h.frame = CGRectMake(6, y, 240, 26);
        [self.content addSubview:h]; y += 30;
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
        check(@"distance",        &g.visual.distance);
        check(@"china hat",       &g.visual.chinaHat);
        check(@"radar",           &g.visual.radar);
        check(@"crosshair",       &g.visual.crosshair);
        check(@"fps meter",       &g.visual.fpsMeter);
        check(@"show fov",        &g.visual.showFov);
    } else {
        header(@"gameplay");
        check(@"speed hack",      &g.misc.speedHack);
        slide(@"speed mult",      &g.misc.speedMult, 1.0f, 2.0f);
        check(@"auto pickup",     &g.misc.autoPickup);
        check(@"anti lag",        &g.misc.antiLag);
        header(@"configs");
        check(@"auto save",       &g.misc.autoSave);
        IWButton* save = [[IWButton alloc] initWithTitle:@"save config" act:^{ iw::config_save(); }];
        save.frame = CGRectMake(6, y, W - 20, 42);
        [self.content addSubview:save]; y += 48;
    }

    self.content.frame = CGRectMake(0, 0, W, y + 20);
    [self.scroll setContentSize:CGSizeMake(W, y + 20)];
}
@end

void iw_menu_start() { [[IWMenu shared] start]; }
