#import "OverlayWindow.h"
#include <cmath>

@implementation OverlayPassthroughWindow
- (UIView*)hitTest:(CGPoint)point withEvent:(UIEvent*)event {
    UIView* hit = [super hitTest:point withEvent:event];
    if (!hit || hit == self.rootViewController.view || hit == self) {
        return nil;
    }
    return hit;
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
    return hit;
}
@end

@implementation OverlayGestureTapView {
    CGPoint _downPt;
    BOOL _haveDown;
    BOOL _dragged;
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
    [[UIColor colorWithRed:0.14 green:0.78 blue:1.0 alpha:0.18] setFill];
    UIBezierPath* p = [UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:rect.size.height * 0.5];
    [p fill];
}
@end

@implementation ZNeonFrameView
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.userInteractionEnabled = NO;
        self.opaque = NO;
        self.backgroundColor = [UIColor clearColor];
    }
    return self;
}

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;
    CGRect r = CGRectInset(rect, 1.5, 1.5);
    UIBezierPath* path = [UIBezierPath bezierPathWithRoundedRect:r cornerRadius:16.0];
    CGContextSaveGState(ctx);
    CGContextSetShadowWithColor(ctx, CGSizeZero, 8.0, [UIColor colorWithRed:0.15 green:0.82 blue:1.0 alpha:0.6].CGColor);
    [[UIColor colorWithRed:0.20 green:0.85 blue:1.0 alpha:0.75] setStroke];
    path.lineWidth = 1.5;
    [path stroke];
    CGContextRestoreGState(ctx);
}
@end

@implementation ZNewYearArt
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.userInteractionEnabled = NO;
        self.opaque = NO;
        self.backgroundColor = [UIColor clearColor];
    }
    return self;
}

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;
    [[UIColor colorWithRed:1.0 green:0.82 blue:0.35 alpha:0.10] setFill];
    CGContextFillEllipseInRect(ctx, CGRectMake(rect.size.width - 60, -14, 72, 72));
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
    [[UIColor colorWithWhite:0.04 alpha:0.6] setFill];
    [[UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:12.0] fill];
    [self drawText:@"0xPOSEIDON READY"
            center:CGPointMake(CGRectGetMidX(rect), CGRectGetMidY(rect))
              font:[UIFont boldSystemFontOfSize:13.0]
             color:[UIColor colorWithRed:0.25 green:0.90 blue:1.0 alpha:1.0]];
}
@end

@implementation ZProgHUD
- (void)ensureUI {
    if (_win) return;
    _win = [[OverlayPassthroughWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    _win.windowLevel = UIWindowLevelAlert + 50;
    _card = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 260, 86)];
    _card.center = CGPointMake(CGRectGetMidX(_win.bounds), 70.0);
    _card.backgroundColor = [UIColor colorWithRed:0.07 green:0.08 blue:0.12 alpha:0.92];
    _card.layer.cornerRadius = 12.0;

    _titleLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, 10, 232, 20)];
    _titleLbl.font = [UIFont boldSystemFontOfSize:13.0];
    _titleLbl.textColor = [UIColor whiteColor];

    _detailLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, 32, 232, 18)];
    _detailLbl.font = [UIFont systemFontOfSize:11.0];
    _detailLbl.textColor = [UIColor colorWithWhite:0.80 alpha:1.0];

    _bar = [[UIProgressView alloc] initWithFrame:CGRectMake(14, 58, 232, 4)];
    _spin = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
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
