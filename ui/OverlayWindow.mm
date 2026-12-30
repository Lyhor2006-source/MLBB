#import "OverlayWindow.h"
#include <cmath>

static UIColor* ZGold(CGFloat a) {
    return [UIColor colorWithRed:0.980 green:0.804 blue:0.392 alpha:a];
}

static UIColor* ZObsidian(CGFloat a) {
    return [UIColor colorWithRed:0.031 green:0.027 blue:0.059 alpha:a];
}

@implementation OverlayPassthroughWindow
- (UIView*)hitTest:(CGPoint)point withEvent:(UIEvent*)event {
    UIView* hit = [super hitTest:point withEvent:event];
    if (!hit || hit == self || hit == self.rootViewController.view) {
        return nil;
    }
    if ([hit isKindOfClass:[OverlaySecureField class]]) {
        return nil;
    }
    // Only capture touches belonging to the menu panel, floating toggle bubble,
    // a visible FAB button, or a presented modal controller (e.g. skin browser).
    UIView* presented = self.rootViewController.presentedViewController.view;
    for (UIView* v = hit; v; v = v.superview) {
        NSString* cls = NSStringFromClass([v class]);
        if ([cls isEqualToString:@"OverlayMenuPanel"] ||
            [cls isEqualToString:@"OverlayGestureTapView"] ||
            (presented && v == presented)) {
            return hit;
        }
        if ([v isKindOfClass:[UIButton class]] && [NSStringFromClass([v.superview class]) isEqualToString:@"OverlayRootView"]) {
            return hit;
        }
    }
    return nil;
}
@end

@implementation OverlayRotateController
- (BOOL)shouldAutorotate { return NO; }
- (UIInterfaceOrientationMask)supportedInterfaceOrientations { return UIInterfaceOrientationMaskLandscape; }
- (UIInterfaceOrientation)preferredInterfaceOrientationForPresentation { return UIInterfaceOrientationLandscapeRight; }
- (BOOL)prefersStatusBarHidden { return YES; }
- (BOOL)prefersHomeIndicatorAutoHidden { return NO; }
- (UIRectEdge)preferredScreenEdgesDeferringSystemGestures { return UIRectEdgeAll; }
- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [self setNeedsStatusBarAppearanceUpdate];
    [self setNeedsUpdateOfScreenEdgesDeferringSystemGestures];
}
@end

@implementation OverlaySecureField
- (BOOL)canBecomeFirstResponder { return NO; }
- (BOOL)becomeFirstResponder { return NO; }
- (BOOL)canPerformAction:(SEL)action withSender:(id)sender { return NO; }
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer*)gestureRecognizer { return NO; }

- (UIView*)zCanvas {
    if (_zCanvas) return _zCanvas;
    for (UIView* sub in self.subviews) {
        NSString* cls = NSStringFromClass([sub class]);
        if ([cls containsString:@"Canvas"] || [cls containsString:@"TextLayout"]) {
            _zCanvas = sub;
            _zCanvas.userInteractionEnabled = YES;
            return _zCanvas;
        }
    }
    _zCanvas = self.subviews.firstObject;
    return _zCanvas;
}

- (UIView*)hitTest:(CGPoint)point withEvent:(UIEvent*)event {
    UIView* hit = [super hitTest:point withEvent:event];
    UIView* canvas = self.zCanvas;
    if (!hit || hit == self || hit == canvas) return nil;
    for (UIView* v = hit; v && v != self; v = v.superview) {
        if (v == canvas) return hit;
    }
    return nil;
}
@end

@implementation OverlayGestureTapView {
    CGPoint _downPt;
    BOOL _haveDown;
    BOOL _dragged;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.opaque = NO;
        self.backgroundColor = [UIColor clearColor];
        self.layer.cornerRadius = frame.size.width * 0.5;
        UIPanGestureRecognizer* pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(dragBubble:)];
        [self addGestureRecognizer:pan];
    }
    return self;
}

- (void)dragBubble:(UIPanGestureRecognizer*)gr {
    UIView* sv = self.superview;
    if (!sv) return;
    CGPoint d = [gr translationInView:sv];
    CGPoint nc = CGPointMake(self.center.x + d.x, self.center.y + d.y);
    CGFloat hw = self.bounds.size.width * 0.5 + 4.0;
    CGFloat hh = self.bounds.size.height * 0.5 + 4.0;
    nc.x = MAX(hw, MIN(sv.bounds.size.width - hw, nc.x));
    nc.y = MAX(hh, MIN(sv.bounds.size.height - hh, nc.y));
    self.center = nc;
    [gr setTranslation:CGPointZero inView:sv];
}

- (UIView*)hitTest:(CGPoint)point withEvent:(UIEvent*)event {
    return CGRectContainsPoint(self.bounds, point) ? self : nil;
}

- (void)touchesBegan:(NSSet<UITouch*>*)touches withEvent:(UIEvent*)event {
    _downPt = [[touches anyObject] locationInView:self];
    _haveDown = YES;
    _dragged = NO;
}

- (void)touchesMoved:(NSSet<UITouch*>*)touches withEvent:(UIEvent*)event {
    if (!_haveDown) return;
    CGPoint p = [[touches anyObject] locationInView:self];
    if (std::hypot(p.x - _downPt.x, p.y - _downPt.y) > 8.0) _dragged = YES;
}

- (void)touchesEnded:(NSSet<UITouch*>*)touches withEvent:(UIEvent*)event {
    if (_haveDown && !_dragged) {
        [[NSNotificationCenter defaultCenter] postNotificationName:@"PoseidonToggleMenuNotification" object:self];
    }
    _haveDown = NO;
}

- (void)touchesCancelled:(NSSet<UITouch*>*)touches withEvent:(UIEvent*)event {
    _haveDown = NO;
}

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;

    // Exact Zetta rounded-square floating pill (cornerRadius = 9.0, 1.5pt gold border, glow)
    CGRect badge = CGRectInset(rect, 7.0, 7.0);
    UIBezierPath* p = [UIBezierPath bezierPathWithRoundedRect:badge cornerRadius:9.0];

    CGContextSaveGState(ctx);
    CGContextSetShadowWithColor(ctx, CGSizeZero, 6.0, [ZGold(0.55) CGColor]);
    [ZObsidian(0.95) setFill];
    [p fill];
    CGContextRestoreGState(ctx);

    [ZGold(0.90) setStroke];
    p.lineWidth = 1.5;
    [p stroke];

    UIBezierPath* inner = [UIBezierPath bezierPathWithRoundedRect:CGRectInset(badge, 2.5, 2.5) cornerRadius:6.8];
    [[UIColor colorWithRed:1.0 green:0.941 blue:0.753 alpha:0.22] setStroke];
    inner.lineWidth = 0.8;
    [inner stroke];

    NSDictionary* attrs = @{
        NSFontAttributeName: [UIFont boldSystemFontOfSize:19.0],
        NSForegroundColorAttributeName: [UIColor whiteColor]
    };
    NSString* mark = @"Ψ";
    CGSize sz = [mark sizeWithAttributes:attrs];
    [mark drawAtPoint:CGPointMake(CGRectGetMidX(rect) - sz.width * 0.5,
                                  CGRectGetMidY(rect) - sz.height * 0.5 - 0.5)
       withAttributes:attrs];
}
@end

@implementation ZNeonFrameView
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.userInteractionEnabled = NO;
        self.opaque = NO;
        self.backgroundColor = [UIColor clearColor];
        self.contentMode = UIViewContentModeRedraw;
    }
    return self;
}

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx || rect.size.width < 60.0 || rect.size.height < 60.0) return;

    CGRect insetRect = CGRectInset(rect, 3.0, 3.0);
    UIBezierPath* path = [UIBezierPath bezierPathWithRoundedRect:insetRect cornerRadius:16.0];
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    NSArray* colors = @[
        (__bridge id)[UIColor colorWithRed:1.000 green:0.941 blue:0.753 alpha:1.0].CGColor,
        (__bridge id)[UIColor colorWithRed:0.980 green:0.804 blue:0.408 alpha:1.0].CGColor,
        (__bridge id)[UIColor colorWithRed:0.784 green:0.545 blue:0.224 alpha:1.0].CGColor,
        (__bridge id)[UIColor colorWithRed:0.349 green:0.227 blue:0.094 alpha:1.0].CGColor
    ];
    CGFloat locs[4] = { 0.0, 0.25, 0.65, 1.0 };
    CGGradientRef grad = CGGradientCreateWithColors(cs, (__bridge CFArrayRef)colors, locs);

    CGContextSaveGState(ctx);
    CGContextSetShadowWithColor(ctx, CGSizeZero, 6.0, [ZGold(0.34) CGColor]);
    CGContextAddPath(ctx, path.CGPath);
    CGContextSetLineWidth(ctx, 1.4);
    CGContextReplacePathWithStrokedPath(ctx);
    CGContextClip(ctx);
    CGContextDrawLinearGradient(ctx, grad,
                                CGPointMake(0, 0),
                                CGPointMake(rect.size.width, rect.size.height),
                                0);
    CGContextRestoreGState(ctx);

    CGGradientRelease(grad);
    CGColorSpaceRelease(cs);
}
@end

@implementation ZNewYearArt
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.userInteractionEnabled = NO;
        self.opaque = NO;
        self.backgroundColor = [UIColor clearColor];
        self.contentMode = UIViewContentModeRedraw;
    }
    return self;
}

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;

    // Warm gold ambient corner glow (top-right & top-left subtle highlights)
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    NSArray* colors = @[
        (__bridge id)[UIColor colorWithRed:0.980 green:0.804 blue:0.392 alpha:0.12].CGColor,
        (__bridge id)[UIColor colorWithRed:0.980 green:0.804 blue:0.392 alpha:0.0].CGColor
    ];
    CGGradientRef grad = CGGradientCreateWithColors(cs, (__bridge CFArrayRef)colors, nullptr);
    CGPoint center = CGPointMake(rect.size.width - 42.0, 12.0);
    CGContextDrawRadialGradient(ctx, grad, center, 0.0, center, 130.0, 0);
    CGGradientRelease(grad);
    CGColorSpaceRelease(cs);

    // Delicate top-right gold filigree arcs
    CGContextSaveGState(ctx);
    [[UIColor colorWithRed:0.980 green:0.804 blue:0.392 alpha:0.14] setStroke];
    CGContextSetLineWidth(ctx, 0.8);
    CGContextStrokeEllipseInRect(ctx, CGRectMake(rect.size.width - 68, -28, 76, 76));
    CGContextStrokeEllipseInRect(ctx, CGRectMake(rect.size.width - 48, -18, 48, 48));
    CGContextRestoreGState(ctx);
}
@end

@implementation OverlayIntroView
- (void)drawText:(NSString*)text center:(CGPoint)center font:(UIFont*)font color:(UIColor*)color {
    NSDictionary* attrs = @{ NSFontAttributeName: font, NSForegroundColorAttributeName: color };
    CGSize sz = [text sizeWithAttributes:attrs];
    [text drawAtPoint:CGPointMake(center.x - sz.width * 0.5, center.y - sz.height * 0.5) withAttributes:attrs];
}

- (void)tick {
    CFTimeInterval now = CACurrentMediaTime();
    if (_shownAt == 0.0) _shownAt = now;
    _progress = MIN(1.0f, (float)((now - _shownAt) / 0.8));
    if (_progress >= 1.0f && !_success) {
        _success = YES;
        _successAt = now;
    }
    [self setNeedsDisplay];
    if (_success && (now - _successAt) > 0.35) {
        [_link invalidate];
        _link = nil;
        [self removeFromSuperview];
    }
}

- (void)drawRect:(CGRect)rect {
    [ZObsidian(0.85) setFill];
    [[UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:12.0] fill];
    [self drawText:@"0xPOSEIDON READY"
            center:CGPointMake(CGRectGetMidX(rect), CGRectGetMidY(rect))
              font:[UIFont boldSystemFontOfSize:13.0]
             color:ZGold(1.0)];
}
@end

@implementation ZProgHUD
- (void)ensureUI {
    if (_win) return;
    _win = [[OverlayPassthroughWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    _win.windowLevel = UIWindowLevelAlert + 50;
    _card = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 260, 86)];
    _card.center = CGPointMake(CGRectGetMidX(_win.bounds), 70.0);
    _card.backgroundColor = ZObsidian(0.94);
    _card.layer.cornerRadius = 12.0;
    _card.layer.borderWidth = 1.0;
    _card.layer.borderColor = ZGold(0.45).CGColor;

    _titleLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, 10, 232, 20)];
    _titleLbl.font = [UIFont boldSystemFontOfSize:13.0];
    _titleLbl.textColor = [UIColor colorWithRed:0.984 green:0.949 blue:0.970 alpha:1.0];

    _detailLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, 32, 232, 18)];
    _detailLbl.font = [UIFont systemFontOfSize:11.0];
    _detailLbl.textColor = [UIColor colorWithRed:0.655 green:0.612 blue:0.541 alpha:0.90];

    _bar = [[UIProgressView alloc] initWithFrame:CGRectMake(14, 58, 232, 4)];
    _bar.progressTintColor = ZGold(1.0);
    _spin = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    _spin.color = ZGold(1.0);
    _spin.center = CGPointMake(238, 20);

    [_card addSubview:_titleLbl];
    [_card addSubview:_detailLbl];
    [_card addSubview:_bar];
    [_card addSubview:_spin];
    [_win addSubview:_card];
}

- (void)begin:(NSString*)title {
    [self ensureUI];
    _titleLbl.text = title;
    _detailLbl.text = @"";
    _bar.progress = 0.0f;
    _win.hidden = NO;
}

- (void)setFrac:(float)frac detail:(NSString*)detail {
    [self ensureUI];
    _bar.progress = frac;
    _detailLbl.text = detail;
}

- (void)busy:(NSString*)title detail:(NSString*)detail {
    [self begin:title];
    _detailLbl.text = detail;
    [_spin startAnimating];
}

- (void)finish:(NSString*)detail success:(BOOL)ok {
    [_spin stopAnimating];
    _detailLbl.text = detail;
    _bar.progress = ok ? 1.0f : _bar.progress;
    NSUInteger curToken = ++_token;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (self.token == curToken) self.win.hidden = YES;
    });
}
@end
