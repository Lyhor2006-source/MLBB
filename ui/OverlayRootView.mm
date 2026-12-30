#import "OverlayRootView.h"
#import "ZGPUView.h"
#import "PoseidonConfig.h"
#import "PoseidonMemory.h"
#import "GameFeatures.h"
#include <algorithm>
#include <cmath>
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
    UILabel* _fpsBadge;
    CADisplayLink* _displayLink;
    CFTimeInterval _fpsStamp;
    int _frameCount;
    int _lastAppliedFps;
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
        _fpsBadge.userInteractionEnabled = NO;
        _fpsBadge.hidden = YES;
        [self addSubview:_fpsBadge];

        _fpsStamp = CACurrentMediaTime();
        _displayLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(render:)];
        [_displayLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
    }
    return self;
}

- (UIView*)hitTest:(CGPoint)point withEvent:(UIEvent*)event {
    for (UIView* sub in self.subviews.reverseObjectEnumerator) {
        if (sub.hidden || !sub.userInteractionEnabled || sub.alpha <= 0.01) continue;
        CGPoint pt = [self convertPoint:point toView:sub];
        UIView* hit = [sub hitTest:pt withEvent:event];
        if (hit) return hit;
    }
    return nil;
}

- (UIButton*)makeFab:(NSString*)title frame:(CGRect)f action:(SEL)sel drag:(SEL)dragSel {
    UIButton* b = [UIButton buttonWithType:UIButtonTypeCustom];
    b.frame = f;
    b.layer.cornerRadius = f.size.width * 0.5;
    b.backgroundColor = [UIColor colorWithRed:0.031 green:0.027 blue:0.059 alpha:0.92];
    b.layer.borderWidth = 1.4;
    b.layer.borderColor = [UIColor colorWithRed:0.980 green:0.804 blue:0.392 alpha:0.85].CGColor;
    [b setTitleColor:[UIColor colorWithRed:0.984 green:0.949 blue:0.970 alpha:1.0] forState:UIControlStateNormal];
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

static void ColorToRGBA(UIColor* col, float& r, float& g, float& b, float& a) {
    CGFloat cr = 1, cg = 0.24, cb = 0.28, ca = 1;
    if (col) [col getRed:&cr green:&cg blue:&cb alpha:&ca];
    r = (float)cr; g = (float)cg; b = (float)cb; a = (float)ca;
}

- (void)drawESPPlayers:(const std::vector<Poseidon::EntitySnapshot>&)players
           localPlayer:(const Poseidon::EntitySnapshot&)local
                camera:(uintptr_t)cam
               screenW:(float)sw
               screenH:(float)sh
                scaleX:(float)sx
                scaleY:(float)sy {
    const Poseidon::Settings& s = Poseidon::Settings::Shared();
    if (!local.valid || !cam) return;

    Poseidon::Vec3 localScr{};
    bool hasLocalScr = Poseidon::Il2Cpp::WorldToScreen(cam, local.worldPos, localScr);
    float lx = sw * 0.5f, ly = sh * 0.5f;
    if (hasLocalScr) {
        lx = localScr.x / sx;
        ly = sh - (localScr.y / sy);
    }

    float er, eg, eb, ea; ColorToRGBA(s.ColorForSwatch(s.enemyColorIdx), er, eg, eb, ea);
    float ar, ag, ab, aa; ColorToRGBA(s.ColorForSwatch(s.allyColorIdx), ar, ag, ab, aa);

    for (const auto& p : players) {
        if (!p.valid || p.isDead || p.guid == local.guid) continue;
        bool isTeammate = (local.campType != 0 && p.campType == local.campType);
        if (isTeammate && !s.teammateBoxes && !s.radarTeammates) continue;

        Poseidon::Vec3 foot{}, head{};
        Poseidon::Vec3 headWorld = { p.worldPos.x, p.worldPos.y + 2.2f, p.worldPos.z };
        if (!Poseidon::Il2Cpp::WorldToScreen(cam, p.worldPos, foot)) continue;
        bool hasHead = Poseidon::Il2Cpp::WorldToScreen(cam, headWorld, head);

        float fx = foot.x / sx;
        float fy = sh - (foot.y / sy);
        float hy = hasHead ? (sh - (head.y / sy)) : (fy - 44.0f);
        float boxH = std::max(26.0f, std::min(120.0f, fabsf(fy - hy)));
        float boxW = boxH * 0.58f;
        float bx = fx - boxW * 0.5f;
        float by = fy - boxH;

        float r = isTeammate ? ar : er;
        float g = isTeammate ? ag : eg;
        float b = isTeammate ? ab : eb;

        // ESP Line: green if in sight, red if hidden in fog/bush, blue for teammates
        if (s.espLines && !isTeammate) {
            if (p.isVisibleInSight) [_gpuView line:lx y0:ly x1:fx y1:fy t:1.2f r:0.20f g:0.95f b:0.45f a:0.85f];
            else [_gpuView line:lx y0:ly x1:fx y1:fy t:1.2f r:1.0f g:0.22f b:0.25f a:0.85f];
        } else if (s.espLines && isTeammate) {
            [_gpuView line:lx y0:ly x1:fx y1:fy t:1.0f r:0.25f g:0.70f b:1.0f a:0.65f];
        }

        if ((isTeammate && s.teammateBoxes) || (!isTeammate && s.enemyBoxes)) {
            float lw = s.boxThickness;
            if (s.enemyBoxStyle == 1) { // Corners
                float cw = boxW * 0.28f, ch = boxH * 0.24f;
                [_gpuView line:bx y0:by x1:bx + cw y1:by t:lw r:r g:g b:b a:0.95f];
                [_gpuView line:bx y0:by x1:bx y1:by + ch t:lw r:r g:g b:b a:0.95f];
                [_gpuView line:bx + boxW - cw y0:by x1:bx + boxW y1:by t:lw r:r g:g b:b a:0.95f];
                [_gpuView line:bx + boxW y0:by x1:bx + boxW y1:by + ch t:lw r:r g:g b:b a:0.95f];
                [_gpuView line:bx y0:by + boxH - ch x1:bx y1:by + boxH t:lw r:r g:g b:b a:0.95f];
                [_gpuView line:bx y0:by + boxH x1:bx + cw y1:by + boxH t:lw r:r g:g b:b a:0.95f];
                [_gpuView line:bx + boxW - cw y0:by + boxH x1:bx + boxW y1:by + boxH t:lw r:r g:g b:b a:0.95f];
                [_gpuView line:bx + boxW y0:by + boxH - ch x1:bx + boxW y1:by + boxH t:lw r:r g:g b:b a:0.95f];
            } else if (s.enemyBoxStyle == 3) { // Filled
                [_gpuView rect:bx y:by w:boxW h:boxH r:r g:g b:b a:0.20f];
                [_gpuView frame:bx y:by w:boxW h:boxH t:lw r:r g:g b:b a:0.95f];
            } else if (s.enemyBoxStyle == 4) { // 3D
                [_gpuView frame:bx + 4 y:by - 4 w:boxW h:boxH t:lw * 0.7f r:r g:g b:b a:0.55f];
                [_gpuView line:bx y0:by x1:bx + 4 y1:by - 4 t:lw * 0.7f r:r g:g b:b a:0.55f];
                [_gpuView line:bx + boxW y0:by x1:bx + boxW + 4 y1:by - 4 t:lw * 0.7f r:r g:g b:b a:0.55f];
                [_gpuView line:bx y0:by + boxH x1:bx + 4 y1:by + boxH - 4 t:lw * 0.7f r:r g:g b:b a:0.55f];
                [_gpuView line:bx + boxW y0:by + boxH x1:bx + boxW + 4 y1:by + boxH - 4 t:lw * 0.7f r:r g:g b:b a:0.55f];
                [_gpuView frame:bx y:by w:boxW h:boxH t:lw r:r g:g b:b a:0.95f];
            } else if (s.enemyBoxStyle == 5) { // Double
                [_gpuView frame:bx y:by w:boxW h:boxH t:lw r:r g:g b:b a:0.95f];
                [_gpuView frame:bx + 2.5f y:by + 2.5f w:boxW - 5.0f h:boxH - 5.0f t:lw * 0.7f r:r g:g b:b a:0.65f];
            } else if (s.enemyBoxStyle == 7) { // Diamond
                float mx = bx + boxW * 0.5f, my = by + boxH * 0.5f;
                [_gpuView line:mx y0:by x1:bx + boxW y1:my t:lw r:r g:g b:b a:0.95f];
                [_gpuView line:bx + boxW y0:my x1:mx y1:by + boxH t:lw r:r g:g b:b a:0.95f];
                [_gpuView line:mx y0:by + boxH x1:bx y1:my t:lw r:r g:g b:b a:0.95f];
                [_gpuView line:bx y0:my x1:mx y1:by t:lw r:r g:g b:b a:0.95f];
            } else {
                [_gpuView frame:bx y:by w:boxW h:boxH t:lw r:r g:g b:b a:0.92f];
            }
        }

        if (s.hpBars && p.hpMax > 0) {
            float hpPct = std::max(0.0f, std::min(1.0f, (float)p.hp / (float)p.hpMax));
            float bw = boxW * (s.hpBarW / 100.0f);
            float bh = std::max(2.5f, s.hpBarH);
            float barX = fx - bw * 0.5f;
            float barY = by - bh - 4.0f;
            if (s.hpBarStyle == 2) { // Blocks
                int segs = 5;
                float sw = (bw - (segs - 1) * 1.5f) / segs;
                for (int k = 0; k < segs; ++k) {
                    bool on = ((k + 1) / (float)segs) <= hpPct + 0.08f;
                    [_gpuView rect:barX + k * (sw + 1.5f) y:barY w:sw h:bh r:on ? (1.0f - hpPct) : 0.2f g:on ? hpPct : 0.2f b:0.22f a:on ? 0.95f : 0.35f];
                }
            } else if (s.hpBarStyle == 6) { // Hollow
                [_gpuView frame:barX y:barY w:bw h:bh t:1.0f r:(1.0f - hpPct) g:hpPct b:0.22f a:0.95f];
                [_gpuView rect:barX + 1 y:barY + 1 w:std::max(0.0f, bw * hpPct - 2.0f) h:std::max(1.0f, bh - 2.0f) r:(1.0f - hpPct) g:hpPct b:0.22f a:0.60f];
            } else {
                [_gpuView rect:barX - 1 y:barY - 1 w:bw + 2 h:bh + 2 r:0 g:0 b:0 a:0.65f];
                [_gpuView rect:barX y:barY w:bw * hpPct h:bh r:(1.0f - hpPct) g:hpPct b:0.22f a:0.95f];
            }
        }

        if ((s.heroNames || s.distanceText) && !s.streamerMode) {
            float dx = p.worldPos.x - local.worldPos.x;
            float dz = p.worldPos.z - local.worldPos.z;
            float dist = std::sqrt(dx * dx + dz * dz);
            NSString* label = s.distanceText
                ? [NSString stringWithFormat:@"%s %.0fm", p.heroName, dist]
                : [NSString stringWithUTF8String:p.heroName];
            [_gpuView textAt:label x:fx y:by - 20.0f size:s.nameFont bold:YES anchor:1 r:r g:g b:b a:1.0f];
        }

        // Skill Cooldowns under box
        if (!isTeammate && s.skillCooldowns && !p.cooldowns.empty()) {
            float cx = fx - ((float)p.cooldowns.size() * 14.0f) * 0.5f;
            for (const auto& cd : p.cooldowns) {
                if (cd.active) {
                    NSString* txt = [NSString stringWithFormat:@"%.0f", cd.remainingSec];
                    [_gpuView rect:cx y:fy + 2 w:13 h:13 r:0.9f g:0.15f b:0.15f a:0.85f];
                    if (s.cdCountdownNumbers) {
                        [_gpuView textAt:txt x:cx + 6.5f y:fy + 2 size:9.0f bold:YES anchor:1 r:1 g:1 b:1 a:1];
                    }
                } else {
                    [_gpuView rect:cx y:fy + 2 w:13 h:13 r:0.15f g:0.88f b:0.35f a:0.85f];
                }
                cx += 15.0f;
            }
        }
    }
}

- (void)drawMonsters:(const std::vector<Poseidon::EntitySnapshot>&)monsters
              camera:(uintptr_t)cam
             screenW:(float)sw
             screenH:(float)sh
              scaleX:(float)sx
              scaleY:(float)sy {
    const Poseidon::Settings& s = Poseidon::Settings::Shared();
    if (!s.monstersShow || !cam) return;

    for (const auto& m : monsters) {
        if (!m.valid || m.isDead) continue;
        if (!s.monstersThroughFog && !m.isVisibleInSight) continue;
        Poseidon::Vec3 scr{};
        if (!Poseidon::Il2Cpp::WorldToScreen(cam, m.worldPos, scr)) continue;
        float mx = scr.x / sx;
        float my = sh - (scr.y / sy);

        if (s.monsterHp && m.hpMax > 0) {
            float pct = std::max(0.0f, std::min(1.0f, (float)m.hp / (float)m.hpMax));
            [_gpuView rect:mx - 18 y:my - 6 w:36 h:4 r:0 g:0 b:0 a:0.7f];
            [_gpuView rect:mx - 17 y:my - 5 w:34 * pct h:2.5f r:1.0f g:0.75f b:0.20f a:0.95f];
        }
    }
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
        if (s.forceHighFps && _lastAppliedFps != s.fpsTarget) {
            Poseidon::Il2Cpp::SetTargetFrameRate(s.fpsTarget);
            _lastAppliedFps = s.fpsTarget;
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

    if (s.gates.maintenance || (!s.espMaster && !s.radarOn && !s.aimbotOn && !s.droneView)) {
        if ([_gpuView ready]) {
            [_gpuView beginW:self.bounds.size.width h:self.bounds.size.height];
            [_gpuView endFrame];
        }
        return;
    }

    std::vector<Poseidon::EntitySnapshot> players;
    std::vector<Poseidon::EntitySnapshot> monsters;
    Poseidon::EntitySnapshot localPlayer{};
    uintptr_t cam = Poseidon::Il2Cpp::GetMainCamera();
    Poseidon::Il2Cpp::ScanBattleEntities(players, monsters, localPlayer);
    Poseidon::Features::TickAll(cam, players, localPlayer);

    if (s.gates.gpuEspEnabled && [_gpuView ready]) {
        float sw = (float)self.bounds.size.width;
        float sh = (float)self.bounds.size.height;
        int pw = cam ? Poseidon::Il2Cpp::GetCameraPixelWidth(cam) : 0;
        int ph = cam ? Poseidon::Il2Cpp::GetCameraPixelHeight(cam) : 0;
        float sx = (pw > 0 && sw > 0) ? ((float)pw / sw) : (float)[UIScreen mainScreen].scale;
        float sy = (ph > 0 && sh > 0) ? ((float)ph / sh) : (float)[UIScreen mainScreen].scale;

        [_gpuView beginW:sw h:sh];
        if (s.espMaster && cam) {
            [self drawESPPlayers:players localPlayer:localPlayer camera:cam screenW:sw screenH:sh scaleX:sx scaleY:sy];
            [self drawMonsters:monsters camera:cam screenW:sw screenH:sh scaleX:sx scaleY:sy];
        }
        if (s.radarOn) {
            [_gpuView frame:14 y:14 w:110 h:110 t:1.0 r:1.0 g:1.0 b:1.0 a:s.radarFrame ? 0.45f : 0.0f];
            if (localPlayer.valid) {
                for (const auto& p : players) {
                    if (!p.valid || p.isDead || p.guid == localPlayer.guid) continue;
                    bool mate = (localPlayer.campType != 0 && p.campType == localPlayer.campType);
                    if (mate && !s.radarTeammates) continue;
                    float nx = 14.0f + 55.0f + std::max(-50.0f, std::min(50.0f, (p.worldPos.x / 70.0f) * 55.0f));
                    float ny = 14.0f + 55.0f - std::max(-50.0f, std::min(50.0f, (p.worldPos.z / 70.0f) * 55.0f));
                    [_gpuView disc:nx y:ny radius:3.2f r:(mate ? 0.22f : 1.0f) g:(mate ? 0.72f : 0.22f) b:(mate ? 1.0f : 0.25f) a:0.95f];
                }
            }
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
    std::vector<Poseidon::EntitySnapshot> players, monsters;
    Poseidon::EntitySnapshot local{};
    Poseidon::Il2Cpp::ScanBattleEntities(players, monsters, local);
    Poseidon::Features::TriggerComboForCurrentHero(players, local);
}

- (void)gusionSmartFabTapped:(UIButton*)b {}
- (void)kimmyArmFabTapped:(UIButton*)b { Poseidon::Settings::Shared().kimmyAutoBasic = !Poseidon::Settings::Shared().kimmyAutoBasic; }
- (void)lingBladeFabTapped:(UIButton*)b {}
- (void)lancelotDashFabTapped:(UIButton*)b {}
- (void)kaditaFlkFabTapped:(UIButton*)b {}
- (void)crFabTapped:(UIButton*)b {}

@end
