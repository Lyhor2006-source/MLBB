#import "OverlayRootView.h"
#import "ZGPUView.h"
#import "PoseidonConfig.h"
#import "PoseidonMemory.h"
#import "GameFeatures.h"
#include <vector>

@implementation AimbotOverlayView
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.userInteractionEnabled = NO;
        self.opaque = NO;
        self.backgroundColor = [UIColor clearColor];
    }
    return self;
}

- (void)runtimeTick {
    if (!self.hidden) [self setNeedsDisplay];
}

- (void)drawRect:(CGRect)rect {
    const Poseidon::Settings& s = Poseidon::Settings::Shared();
    if (!s.aimbotOn && !s.predictionReticle) return;
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;

    CGPoint center = CGPointMake(CGRectGetMidX(rect), CGRectGetMidY(rect));
    CGFloat radius = 48.0;
    [[UIColor colorWithRed:0.20 green:0.86 blue:1.0 alpha:0.35] setStroke];
    CGContextSetLineWidth(ctx, 1.2);
    CGContextStrokeEllipseInRect(ctx, CGRectMake(center.x - radius, center.y - radius, radius * 2, radius * 2));
}
@end

@implementation OverlayRootView {
    UIButton* _comboFab;
    UIButton* _gusionSmartFab;
    UIButton* _kimmyArmFab;
    UIButton* _lingBladeFab;
    UIButton* _lancelotDashFab;
    UIButton* _kaditaFlkFab;
    UIButton* _crFab;
    UIButton* _jdRoamBtn;
    UIButton* _jdHealBtn;
    UILabel* _fpsBadge;
    CADisplayLink* _displayLink;
    CFTimeInterval _fpsStamp;
    int _frameCount;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.opaque = NO;
        self.backgroundColor = [UIColor clearColor];

        _gpuView = [[ZGPUView alloc] initWithFrame:frame];
        _gpuView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [self addSubview:_gpuView];

        _aimView = [[AimbotOverlayView alloc] initWithFrame:frame];
        _aimView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [self addSubview:_aimView];

        [self buildFloatingActionButtons:frame];

        _fpsBadge = [[UILabel alloc] initWithFrame:CGRectMake((frame.size.width - 120) * 0.5, frame.size.height - 26, 120, 18)];
        _fpsBadge.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin | UIViewAutoresizingFlexibleTopMargin;
        _fpsBadge.font = [UIFont monospacedSystemFontOfSize:11.0 weight:UIFontWeightBold];
        _fpsBadge.textAlignment = NSTextAlignmentCenter;
        _fpsBadge.textColor = [UIColor colorWithRed:0.35 green:0.95 blue:0.55 alpha:1.0];
        _fpsBadge.hidden = YES;
        [self addSubview:_fpsBadge];

        _fpsStamp = CACurrentMediaTime();
        _displayLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(render:)];
        [_displayLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
    }
    return self;
}

- (UIButton*)makeFab:(NSString*)title frame:(CGRect)f action:(SEL)sel drag:(SEL)dragSel {
    UIButton* b = [UIButton buttonWithType:UIButtonTypeCustom];
    b.frame = f;
    b.layer.cornerRadius = f.size.width * 0.5;
    b.backgroundColor = [UIColor colorWithRed:0.06 green:0.08 blue:0.14 alpha:0.85];
    b.layer.borderWidth = 1.4;
    b.layer.borderColor = [UIColor colorWithRed:0.20 green:0.85 blue:1.0 alpha:0.8].CGColor;
    b.titleLabel.font = [UIFont boldSystemFontOfSize:10.0];
    b.titleLabel.numberOfLines = 2;
    b.titleLabel.textAlignment = NSTextAlignmentCenter;
    [b setTitle:title forState:UIControlStateNormal];
    [b addTarget:self action:@selector(btnPressDown:) forControlEvents:UIControlEventTouchDown];
    [b addTarget:self action:@selector(btnPressUp:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside];
    [b addTarget:self action:sel forControlEvents:UIControlEventTouchUpInside];
    if (dragSel) {
        [b addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:dragSel]];
    }
    [self addSubview:b];
    return b;
}

- (void)buildFloatingActionButtons:(CGRect)frame {
    CGFloat rx = frame.size.width - 78.0;
    CGFloat by = frame.size.height - 96.0;
    _comboFab = [self makeFab:@"COMBO" frame:CGRectMake(rx, by, 48, 48) action:@selector(comboFabTapped:) drag:@selector(dragComboFab:)];
    _gusionSmartFab = [self makeFab:@"GS" frame:CGRectMake(rx - 56, by, 42, 42) action:@selector(gusionSmartFabTapped:) drag:@selector(dragButton:)];
    _kimmyArmFab = [self makeFab:@"ARM" frame:CGRectMake(rx - 56, by - 50, 42, 42) action:@selector(kimmyArmFabTapped:) drag:@selector(dragButton:)];
    _lingBladeFab = [self makeFab:@"BLADE" frame:CGRectMake(rx, by - 54, 42, 42) action:@selector(lingBladeFabTapped:) drag:@selector(dragButton:)];
    _lancelotDashFab = [self makeFab:@"DASH" frame:CGRectMake(rx - 106, by, 42, 42) action:@selector(lancelotDashFabTapped:) drag:@selector(dragButton:)];
    _kaditaFlkFab = [self makeFab:@"FLK" frame:CGRectMake(rx - 106, by - 50, 42, 42) action:@selector(kaditaFlkFabTapped:) drag:@selector(dragButton:)];
    _crFab = [self makeFab:@"CABLE" frame:CGRectMake(rx, by - 104, 44, 44) action:@selector(crFabTapped:) drag:@selector(dragCrFab:)];

    _comboFab.hidden = YES;
    _gusionSmartFab.hidden = YES;
    _kimmyArmFab.hidden = YES;
    _lingBladeFab.hidden = YES;
    _lancelotDashFab.hidden = YES;
    _kaditaFlkFab.hidden = YES;
    _crFab.hidden = YES;
}

- (void)render:(CADisplayLink*)link {
    Poseidon::Settings& s = Poseidon::Settings::Shared();
    ++_frameCount;
    CFTimeInterval now = CACurrentMediaTime();
    if (now - _fpsStamp >= 1.0) {
        int fps = (int)(_frameCount / (now - _fpsStamp));
        _fpsBadge.hidden = !s.showFpsCounter;
        if (s.showFpsCounter) {
            _fpsBadge.text = [NSString stringWithFormat:@"%d FPS", fps];
        }
        _fpsStamp = now;
        _frameCount = 0;
    }

    _comboFab.hidden = !s.comboEnabled;
    _gusionSmartFab.hidden = !(s.comboEnabled && s.currentHeroId == 56);
    _kimmyArmFab.hidden = !(s.kimmyAutoBasic && s.currentHeroId == 71);
    _lingBladeFab.hidden = !(s.lingAutoBlade && s.currentHeroId == 84);
    _lancelotDashFab.hidden = !(s.comboEnabled && s.currentHeroId == 47);
    _kaditaFlkFab.hidden = !(s.kaditaFlicker && s.currentHeroId == 75);
    _crFab.hidden = !(s.crFabOn && s.currentHeroId == 17);

    if (s.gates.maintenance || (!s.espMaster && !s.radarOn)) {
        if ([_gpuView ready]) {
            [_gpuView beginW:self.bounds.size.width h:self.bounds.size.height];
            [_gpuView endFrame];
        }
        return;
    }

    std::vector<Poseidon::EntitySnapshot> entities;
    Poseidon::EntitySnapshot localPlayer{};
    uintptr_t cam = Poseidon::Il2Cpp::GetMainCamera();
    Poseidon::Features::TickAll(cam, entities, localPlayer);

    if (s.gates.gpuEspEnabled && [_gpuView ready]) {
        [_gpuView beginW:self.bounds.size.width h:self.bounds.size.height];
        if (s.radarOn) {
            [_gpuView frame:14 y:14 w:110 h:110 t:1.0 r:1.0 g:1.0 b:1.0 a:s.radarFrame ? 0.45f : 0.0f];
        }
        [_gpuView endFrame];
    }
    [_aimView runtimeTick];
}

- (void)toggleESP {
    Poseidon::Settings& s = Poseidon::Settings::Shared();
    s.espMaster = !s.espMaster;
    s.SaveDefaults();
}

- (void)btnPressDown:(UIButton*)b { b.transform = CGAffineTransformMakeScale(0.92, 0.92); }
- (void)btnPressUp:(UIButton*)b { b.transform = CGAffineTransformIdentity; }

- (void)dragButton:(UIPanGestureRecognizer*)gr {
    UIView* v = gr.view;
    CGPoint d = [gr translationInView:self];
    v.center = CGPointMake(v.center.x + d.x, v.center.y + d.y);
    [gr setTranslation:CGPointZero inView:self];
}

- (void)dragComboFab:(UIPanGestureRecognizer*)gr { [self dragButton:gr]; }
- (void)dragCrFab:(UIPanGestureRecognizer*)gr { [self dragButton:gr]; }

- (void)comboFabTapped:(UIButton*)b {
    std::vector<Poseidon::EntitySnapshot> entities;
    Poseidon::EntitySnapshot local{};
    Poseidon::Features::TriggerComboForCurrentHero(entities, local);
}

- (void)gusionSmartFabTapped:(UIButton*)b {}
- (void)kimmyArmFabTapped:(UIButton*)b { Poseidon::Settings::Shared().kimmyAutoBasic = !Poseidon::Settings::Shared().kimmyAutoBasic; }
- (void)lingBladeFabTapped:(UIButton*)b {}
- (void)lancelotDashFabTapped:(UIButton*)b {}
- (void)kaditaFlkFabTapped:(UIButton*)b {}
- (void)crFabTapped:(UIButton*)b {}

@end
