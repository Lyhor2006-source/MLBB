#import "OverlayControls.h"
#import "PoseidonConfig.h"
#import <QuartzCore/QuartzCore.h>

static UIImage* RenderMenuIcon(NSString* kind) {
    NSString* sf = @"sparkles";
    if ([kind isEqualToString:@"eye"]) sf = @"eye.fill";
    else if ([kind isEqualToString:@"hero"]) sf = @"person.2.fill";
    else if ([kind isEqualToString:@"auto"]) sf = @"bolt.fill";
    else if ([kind isEqualToString:@"settings"]) sf = @"slider.horizontal.3";
    else if ([kind isEqualToString:@"target"]) sf = @"scope";
    else if ([kind isEqualToString:@"shield"]) sf = @"shield.lefthalf.filled";
    else if ([kind isEqualToString:@"image"]) sf = @"photo.on.rectangle";
    else if ([kind isEqualToString:@"language"]) sf = @"globe";
    else if ([kind isEqualToString:@"speed"]) sf = @"gauge.with.needle.fill";
    else if ([kind isEqualToString:@"device"]) sf = @"iphone";
    else if ([kind isEqualToString:@"save"]) sf = @"square.and.arrow.down.fill";
    else if ([kind isEqualToString:@"delete"]) sf = @"trash.fill";
    else if ([kind isEqualToString:@"refresh"]) sf = @"arrow.clockwise";
    else if ([kind isEqualToString:@"back"]) sf = @"chevron.left";
    else if ([kind isEqualToString:@"next"]) sf = @"chevron.right";
    else if ([kind isEqualToString:@"close"]) sf = @"xmark";

    if (@available(iOS 13.0, *)) {
        UIImageSymbolConfiguration* cfg = [UIImageSymbolConfiguration configurationWithPointSize:11.0 weight:UIImageSymbolWeightSemibold];
        UIImage* img = [UIImage systemImageNamed:sf withConfiguration:cfg];
        return [img imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    }
    return nil;
}

@implementation ZChip {
    UILabel* _label;
    UIImageView* _icon;
    UIView* _pill;
    UIView* _knob;
    CALayer* _glow; // Left 3.5pt gold accent bar matching Zetta binary layout
    BOOL _on;
    BOOL _locked;
    NSString* _title;
    UIColor* _tint;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.layer.cornerRadius = 9.0;
        self.clipsToBounds = YES;
        _tint = [UIColor colorWithRed:0.980 green:0.804 blue:0.392 alpha:1.0];

        _glow = [CALayer layer];
        [self.layer addSublayer:_glow];

        _icon = [[UIImageView alloc] initWithFrame:CGRectZero];
        _icon.contentMode = UIViewContentModeScaleAspectFit;
        [self addSubview:_icon];

        _label = [[UILabel alloc] initWithFrame:CGRectZero];
        _label.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightSemibold];
        _label.textAlignment = NSTextAlignmentCenter;
        _label.textColor = [UIColor colorWithRed:0.902 green:0.875 blue:0.808 alpha:0.92];
        _label.lineBreakMode = NSLineBreakByTruncatingTail;
        [self addSubview:_label];

        _pill = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 26, 14)];
        _pill.layer.cornerRadius = 7.0;
        _pill.userInteractionEnabled = NO;
        [self addSubview:_pill];

        _knob = [[UIView alloc] initWithFrame:CGRectMake(2, 2, 10, 10)];
        _knob.layer.cornerRadius = 5.0;
        _knob.backgroundColor = [UIColor colorWithRed:0.984 green:0.949 blue:0.970 alpha:1.0];
        [_pill addSubview:_knob];

        [self addTarget:self action:@selector(zTapped) forControlEvents:UIControlEventTouchUpInside];
        [self restyleAnimated:NO];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGRect b = self.bounds;
    _glow.frame = CGRectMake(0.0, 0.0, 3.5, b.size.height);
    _pill.frame = CGRectMake(b.size.width - 8.0 - 26.0, (b.size.height - 14.0) * 0.5, 26.0, 14.0);
    _knob.frame = CGRectMake(_on ? 14.0 : 2.0, 2.0, 10.0, 10.0);
    _icon.frame = CGRectMake(9.0, (b.size.height - 14.0) * 0.5, 14.0, 14.0);
    CGFloat labelW = MAX(0.0, b.size.width - 26.0 - 26.0 - 14.0);
    _label.frame = CGRectMake(26.0, 0.0, labelW, b.size.height);
}

- (void)setTitle:(NSString*)title {
    _title = [title copy];
    _label.text = _title;
}

- (void)setIconKind:(NSString*)iconKind {
    _icon.image = iconKind.length ? RenderMenuIcon(iconKind) : nil;
    [self restyleAnimated:NO];
    [self setNeedsLayout];
}

- (void)setTint:(UIColor*)tint {
    _tint = tint ?: [UIColor colorWithRed:0.980 green:0.804 blue:0.392 alpha:1.0];
    [self restyleAnimated:NO];
}

- (void)setOn:(BOOL)on { [self setOn:on animated:YES]; }

- (void)setOn:(BOOL)on animated:(BOOL)animated {
    _on = on;
    [self restyleAnimated:animated];
}

- (void)setLocked:(BOOL)locked {
    _locked = locked;
    self.alpha = _locked ? 0.42 : 1.0;
}

- (void)restyleAnimated:(BOOL)animated {
    void (^apply)(void) = ^{
        if (self->_on) {
            self.backgroundColor = [self->_tint colorWithAlphaComponent:0.16];
            self.layer.borderWidth = 1.0;
            self.layer.borderColor = [self->_tint colorWithAlphaComponent:0.62].CGColor;
            self->_glow.backgroundColor = [self->_tint colorWithAlphaComponent:0.95].CGColor;
            self->_pill.backgroundColor = self->_tint;
            self->_knob.frame = CGRectMake(14.0, 2.0, 10.0, 10.0);
            self->_label.textColor = [UIColor colorWithRed:0.984 green:0.949 blue:0.970 alpha:1.0];
            self->_icon.tintColor = self->_tint;
        } else {
            self.backgroundColor = [UIColor colorWithRed:0.086 green:0.078 blue:0.122 alpha:0.96];
            self.layer.borderWidth = 1.0;
            self.layer.borderColor = [UIColor colorWithRed:0.980 green:0.804 blue:0.392 alpha:0.24].CGColor;
            self->_glow.backgroundColor = [UIColor clearColor].CGColor;
            self->_pill.backgroundColor = [UIColor colorWithRed:0.114 green:0.102 blue:0.145 alpha:0.82];
            self->_knob.frame = CGRectMake(2.0, 2.0, 10.0, 10.0);
            self->_label.textColor = [UIColor colorWithRed:0.902 green:0.875 blue:0.808 alpha:0.92];
            self->_icon.tintColor = [UIColor colorWithRed:0.655 green:0.612 blue:0.541 alpha:0.82];
        }
    };
    if (animated) {
        [UIView animateWithDuration:0.16 animations:apply];
    } else {
        apply();
    }
}

- (void)popOn {
    [UIView animateWithDuration:0.10 animations:^{
        self.transform = CGAffineTransformMakeScale(1.02, 1.02);
    } completion:^(BOOL done) {
        [UIView animateWithDuration:0.12 animations:^{
            self.transform = CGAffineTransformIdentity;
        }];
    }];
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.alpha = _locked ? 0.42 : (highlighted ? 0.72 : 1.0);
}

- (void)zTapped {
    if (_locked) return;
    [self setOn:!_on animated:YES];
    if (_on) [self popOn];
    [self sendActionsForControlEvents:UIControlEventValueChanged];
}

- (BOOL)isOn { return _on; }
- (NSString*)title { return _title; }
- (UIColor*)tint { return _tint; }
- (BOOL)locked { return _locked; }

@end

@implementation ZInfoButton
@end

@implementation ZClRowTapper
- (void)cardTapped:(UITapGestureRecognizer*)gr {
    UIView* v = gr.view;
    Poseidon::Settings& s = Poseidon::Settings::Shared();
    s.cdMode = (s.cdMode == Poseidon::CooldownStyle::IconRing)
        ? Poseidon::CooldownStyle::TextOnly
        : Poseidon::CooldownStyle::IconRing;
    s.SaveDefaults();
    [v setNeedsLayout];
}
@end

@implementation ZPageBox
@end

UIImage* PoseidonHeroPortrait(int heroId, NSString* heroName) {
    static NSCache<NSNumber*, UIImage*>* cache = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ cache = [NSCache new]; });
    UIImage* hit = [cache objectForKey:@(heroId)];
    if (hit) return hit;

    // 1. Check Documents/heroes/hero_%03d.png (Zetta's exact portrait cache path)
    NSString* fname = [NSString stringWithFormat:@"hero_%03d.png", heroId];
    NSString* docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    NSString* caches = NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES).firstObject;
    NSArray<NSString*>* dirs = @[
        [docs stringByAppendingPathComponent:@"heroes"],
        [caches stringByAppendingPathComponent:@"heroes"],
        docs
    ];
    for (NSString* dir in dirs) {
        NSString* p = [dir stringByAppendingPathComponent:fname];
        UIImage* diskImg = [UIImage imageWithContentsOfFile:p];
        if (diskImg) {
            [cache setObject:diskImg forKey:@(heroId)];
            return diskImg;
        }
    }

    // 2. Fallback: styled 54x54 portrait crest with warm metallic gold rim + initials
    CGSize sz = CGSizeMake(54.0, 54.0);
    UIGraphicsImageRendererFormat* fmt = [UIGraphicsImageRendererFormat preferredFormat];
    fmt.opaque = NO;
    UIGraphicsImageRenderer* r = [[UIGraphicsImageRenderer alloc] initWithSize:sz format:fmt];
    UIImage* img = [r imageWithActions:^(UIGraphicsImageRendererContext* ctx) {
        CGRect bounds = CGRectMake(0, 0, sz.width, sz.height);
        UIBezierPath* rr = [UIBezierPath bezierPathWithRoundedRect:bounds cornerRadius:10.0];
        [rr addClip];

        // Subtle role hue tint based on heroId
        CGFloat hue = ((heroId * 37) % 360) / 360.0;
        UIColor* top = [UIColor colorWithHue:hue saturation:0.42 brightness:0.24 alpha:1.0];
        UIColor* bot = [UIColor colorWithRed:0.051 green:0.043 blue:0.082 alpha:1.0];
        CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
        NSArray* cols = @[(__bridge id)top.CGColor, (__bridge id)bot.CGColor];
        CGGradientRef g = CGGradientCreateWithColors(cs, (__bridge CFArrayRef)cols, nullptr);
        CGContextDrawLinearGradient(ctx.CGContext, g, CGPointMake(0, 0), CGPointMake(0, sz.height), 0);
        CGGradientRelease(g);
        CGColorSpaceRelease(cs);

        // Inner gold crest highlight
        UIBezierPath* rim = [UIBezierPath bezierPathWithRoundedRect:CGRectInset(bounds, 1.0, 1.0) cornerRadius:9.0];
        [[UIColor colorWithRed:0.980 green:0.804 blue:0.392 alpha:0.32] setStroke];
        rim.lineWidth = 1.0;
        [rim stroke];

        NSString* clean = heroName.length ? heroName : [NSString stringWithFormat:@"H%d", heroId];
        NSString* initials = (clean.length >= 2) ? [[clean substringToIndex:2] uppercaseString] : [clean uppercaseString];
        NSDictionary* attrs = @{
            NSFontAttributeName: [UIFont systemFontOfSize:17.0 weight:UIFontWeightHeavy],
            NSForegroundColorAttributeName: [UIColor colorWithRed:0.984 green:0.949 blue:0.970 alpha:0.92]
        };
        CGSize ts = [initials sizeWithAttributes:attrs];
        [initials drawAtPoint:CGPointMake((sz.width - ts.width) * 0.5, (sz.height - ts.height) * 0.5 - 1.0) withAttributes:attrs];
    }];
    if (img) [cache setObject:img forKey:@(heroId)];
    return img;
}

@implementation ZBoxPreview
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.backgroundColor = [UIColor colorWithRed:0.045 green:0.039 blue:0.075 alpha:0.96];
        self.layer.cornerRadius = 10.0;
        self.layer.borderWidth = 1.0;
        self.layer.borderColor = [UIColor colorWithRed:0.980 green:0.804 blue:0.392 alpha:0.24].CGColor;
        _lineW = 1.5f;
    }
    return self;
}

- (void)drawSample:(CGContextRef)ctx rect:(CGRect)box color:(UIColor*)col lineW:(float)lw style:(int)st {
    CGContextSaveGState(ctx);
    [col setStroke];
    [col setFill];
    CGContextSetLineWidth(ctx, lw);
    switch (st) {
        case 1: { // Corners
            CGFloat cw = box.size.width * 0.28, ch = box.size.height * 0.24;
            CGFloat x0 = CGRectGetMinX(box), x1 = CGRectGetMaxX(box);
            CGFloat y0 = CGRectGetMinY(box), y1 = CGRectGetMaxY(box);
            CGPoint pts[] = {
                {x0, y0+ch}, {x0, y0}, {x0+cw, y0},
                {x1-cw, y0}, {x1, y0}, {x1, y0+ch},
                {x0, y1-ch}, {x0, y1}, {x0+cw, y1},
                {x1-cw, y1}, {x1, y1}, {x1, y1-ch}
            };
            for (int k = 0; k < 4; ++k) {
                CGContextMoveToPoint(ctx, pts[k*3].x, pts[k*3].y);
                CGContextAddLineToPoint(ctx, pts[k*3+1].x, pts[k*3+1].y);
                CGContextAddLineToPoint(ctx, pts[k*3+2].x, pts[k*3+2].y);
            }
            CGContextStrokePath(ctx);
            break;
        }
        case 2: { // Rounded
            UIBezierPath* bp = [UIBezierPath bezierPathWithRoundedRect:box cornerRadius:6.0];
            bp.lineWidth = lw;
            [bp stroke];
            break;
        }
        case 3: { // Filled
            [[col colorWithAlphaComponent:0.22] setFill];
            CGContextFillRect(ctx, box);
            CGContextStrokeRect(ctx, box);
            break;
        }
        case 4: { // 3D
            CGRect back = CGRectOffset(box, 5.0, -4.0);
            [[col colorWithAlphaComponent:0.55] setStroke];
            CGContextStrokeRect(ctx, back);
            CGContextMoveToPoint(ctx, CGRectGetMinX(box), CGRectGetMinY(box));
            CGContextAddLineToPoint(ctx, CGRectGetMinX(back), CGRectGetMinY(back));
            CGContextMoveToPoint(ctx, CGRectGetMaxX(box), CGRectGetMinY(box));
            CGContextAddLineToPoint(ctx, CGRectGetMaxX(back), CGRectGetMinY(back));
            CGContextMoveToPoint(ctx, CGRectGetMinX(box), CGRectGetMaxY(box));
            CGContextAddLineToPoint(ctx, CGRectGetMinX(back), CGRectGetMaxY(back));
            CGContextMoveToPoint(ctx, CGRectGetMaxX(box), CGRectGetMaxY(box));
            CGContextAddLineToPoint(ctx, CGRectGetMaxX(back), CGRectGetMaxY(back));
            CGContextStrokePath(ctx);
            [col setStroke];
            CGContextStrokeRect(ctx, box);
            break;
        }
        case 5: { // Double
            CGContextStrokeRect(ctx, box);
            [[col colorWithAlphaComponent:0.6] setStroke];
            CGContextSetLineWidth(ctx, MAX(0.8f, lw * 0.7f));
            CGContextStrokeRect(ctx, CGRectInset(box, 3.0, 3.0));
            break;
        }
        case 6: { // Dashed
            CGFloat dash[2] = {4.0, 3.0};
            CGContextSetLineDash(ctx, 0, dash, 2);
            CGContextStrokeRect(ctx, box);
            break;
        }
        case 7: { // Diamond
            CGFloat mx = CGRectGetMidX(box), my = CGRectGetMidY(box);
            CGContextMoveToPoint(ctx, mx, CGRectGetMinY(box));
            CGContextAddLineToPoint(ctx, CGRectGetMaxX(box), my);
            CGContextAddLineToPoint(ctx, mx, CGRectGetMaxY(box));
            CGContextAddLineToPoint(ctx, CGRectGetMinX(box), my);
            CGContextClosePath(ctx);
            CGContextStrokePath(ctx);
            break;
        }
        default: // 0: Outline
            CGContextStrokeRect(ctx, box);
            break;
    }
    CGContextRestoreGState(ctx);
}

- (void)drawHpSamples:(CGContextRef)ctx rect:(CGRect)rect st:(int)st {
    const Poseidon::Settings& s = Poseidon::Settings::Shared();
    CGFloat bw = MAX(48.0, (rect.size.width * 0.36) * (s.hpBarW / 100.0));
    CGFloat bh = MAX(3.0, MIN(12.0, s.hpBarH));
    CGFloat pcts[2] = {0.78, 0.36};
    UIColor* fills[2] = {
        [UIColor colorWithRed:0.22 green:0.94 blue:0.46 alpha:1.0],
        [UIColor colorWithRed:0.98 green:0.32 blue:0.28 alpha:1.0]
    };
    for (int i = 0; i < 2; ++i) {
        CGFloat x = (i == 0) ? (rect.size.width * 0.27 - bw * 0.5) : (rect.size.width * 0.73 - bw * 0.5);
        CGFloat y = CGRectGetMidY(rect) - bh * 0.5;
        CGRect bg = CGRectMake(x, y, bw, bh);
        CGFloat fw = bw * pcts[i];
        UIColor* fc = fills[i];

        if (st == 1) { // Capsule
            UIBezierPath* pBg = [UIBezierPath bezierPathWithRoundedRect:bg cornerRadius:bh * 0.5];
            [[UIColor colorWithWhite:0 alpha:0.65] setFill]; [pBg fill];
            UIBezierPath* pFg = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(x, y, fw, bh) cornerRadius:bh * 0.5];
            [fc setFill]; [pFg fill];
        } else if (st == 2) { // Blocks
            int segs = 5;
            CGFloat sw = (bw - (segs - 1) * 2.0) / segs;
            for (int k = 0; k < segs; ++k) {
                CGRect seg = CGRectMake(x + k * (sw + 2.0), y, sw, bh);
                BOOL on = ((k + 1) / (CGFloat)segs) <= pcts[i] + 0.1;
                [(on ? fc : [UIColor colorWithWhite:1 alpha:0.15]) setFill];
                CGContextFillRect(ctx, seg);
            }
        } else if (st == 3) { // Gloss
            [[UIColor colorWithWhite:0 alpha:0.65] setFill]; CGContextFillRect(ctx, bg);
            [fc setFill]; CGContextFillRect(ctx, CGRectMake(x, y, fw, bh));
            [[UIColor colorWithWhite:1 alpha:0.35] setFill]; CGContextFillRect(ctx, CGRectMake(x, y, fw, bh * 0.4));
        } else if (st == 4) { // Line
            [[UIColor colorWithWhite:1 alpha:0.18] setFill];
            CGContextFillRect(ctx, CGRectMake(x, CGRectGetMidY(bg) - 1.0, bw, 2.0));
            [fc setFill];
            CGContextFillRect(ctx, CGRectMake(x, CGRectGetMidY(bg) - 1.0, fw, 2.0));
        } else if (st == 5) { // Ticks
            [[UIColor colorWithWhite:0 alpha:0.6] setFill]; CGContextFillRect(ctx, bg);
            [fc setFill]; CGContextFillRect(ctx, CGRectMake(x, y, fw, bh));
            [[UIColor colorWithWhite:0 alpha:0.6] setStroke];
            CGContextSetLineWidth(ctx, 1.0);
            for (int k = 1; k < 4; ++k) {
                CGFloat tx = x + bw * (k * 0.25);
                CGContextMoveToPoint(ctx, tx, y);
                CGContextAddLineToPoint(ctx, tx, y + bh);
            }
            CGContextStrokePath(ctx);
        } else if (st == 6) { // Hollow
            [fc setStroke];
            CGContextSetLineWidth(ctx, 1.2);
            CGContextStrokeRect(ctx, bg);
            [[fc colorWithAlphaComponent:0.55] setFill];
            CGContextFillRect(ctx, CGRectMake(x + 1, y + 1, MAX(0.0, fw - 2), MAX(1.0, bh - 2)));
        } else { // 0: Block
            [[UIColor colorWithWhite:0 alpha:0.65] setFill];
            CGContextFillRect(ctx, CGRectInset(bg, -1, -1));
            [fc setFill];
            CGContextFillRect(ctx, CGRectMake(x, y, fw, bh));
        }
    }
}

- (void)drawNameSamples:(CGRect)rect {
    const Poseidon::Settings& s = Poseidon::Settings::Shared();
    UIColor* colA = s.ColorForSwatch(_colorA);
    UIColor* colB = s.ColorForSwatch(_colorB);
    CGFloat pt = MAX(8.0f, MIN(18.0f, s.nameFont));
    UIFont* f = [UIFont boldSystemFontOfSize:pt];
    if (_style == 1) f = [UIFont systemFontOfSize:pt weight:UIFontWeightRegular];
    else if (_style == 2) f = [UIFont systemFontOfSize:pt weight:UIFontWeightHeavy];
    else if (_style == 3) {
        UIFontDescriptor* d = [[UIFont systemFontOfSize:pt weight:UIFontWeightBold].fontDescriptor
                               fontDescriptorWithDesign:UIFontDescriptorSystemDesignRounded];
        if (d) f = [UIFont fontWithDescriptor:d size:pt];
    } else if (_style == 4) {
        f = [UIFont monospacedSystemFontOfSize:pt weight:UIFontWeightBold];
    }
    NSDictionary* a1 = @{
        NSFontAttributeName: f,
        NSForegroundColorAttributeName: colA,
        NSStrokeColorAttributeName: UIColor.blackColor,
        NSStrokeWidthAttributeName: @(-MAX(0.0f, s.nameOutline) * 2.0)
    };
    NSDictionary* a2 = @{
        NSFontAttributeName: f,
        NSForegroundColorAttributeName: colB,
        NSStrokeColorAttributeName: UIColor.blackColor,
        NSStrokeWidthAttributeName: @(-MAX(0.0f, s.nameOutline) * 2.0)
    };
    NSString* t1 = @"Layla  12.4m";
    NSString* t2 = @"Tigreal  8.1m";
    CGSize s1 = [t1 sizeWithAttributes:a1];
    CGSize s2 = [t2 sizeWithAttributes:a2];
    [t1 drawAtPoint:CGPointMake(rect.size.width * 0.28 - s1.width * 0.5, CGRectGetMidY(rect) - s1.height * 0.5) withAttributes:a1];
    [t2 drawAtPoint:CGPointMake(rect.size.width * 0.72 - s2.width * 0.5, CGRectGetMidY(rect) - s2.height * 0.5) withAttributes:a2];
}

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;
    const Poseidon::Settings& s = Poseidon::Settings::Shared();
    UIColor* colA = s.ColorForSwatch(_colorA);
    UIColor* colB = s.ColorForSwatch(_colorB);

    if (_previewMode == 0 || _previewMode == 3) {
        float lw = MAX(0.8f, _lineW);
        CGRect b1 = CGRectMake(rect.size.width * 0.26 - 18.0, 9.0, 36.0, rect.size.height - 22.0);
        CGRect b2 = CGRectMake(rect.size.width * 0.74 - 18.0, 9.0, 36.0, rect.size.height - 22.0);
        [self drawSample:ctx rect:b1 color:colA lineW:lw style:_style];
        [self drawSample:ctx rect:b2 color:colB lineW:lw style:_style];
        NSDictionary* la = @{
            NSFontAttributeName: [UIFont systemFontOfSize:8.5 weight:UIFontWeightSemibold],
            NSForegroundColorAttributeName: [UIColor colorWithRed:0.655 green:0.612 blue:0.541 alpha:0.9]
        };
        [(_previewMode == 3 ? @"Lord" : @"Enemy") drawAtPoint:CGPointMake(CGRectGetMaxX(b1) + 8.0, CGRectGetMidY(b1) - 6.0) withAttributes:la];
        [(_previewMode == 3 ? @"Camp" : @"Ally") drawAtPoint:CGPointMake(CGRectGetMaxX(b2) + 8.0, CGRectGetMidY(b2) - 6.0) withAttributes:la];
    } else if (_previewMode == 1 || _previewMode == 4) {
        [self drawHpSamples:ctx rect:rect st:_style];
    } else {
        [self drawNameSamples:rect];
    }
}
@end

@implementation ZDraftView
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.opaque = NO;
        self.backgroundColor = [UIColor colorWithRed:0.045 green:0.039 blue:0.075 alpha:0.96];
        self.layer.cornerRadius = 10.0;
        self.layer.borderWidth = 1.0;
        self.layer.borderColor = [UIColor colorWithRed:0.980 green:0.804 blue:0.392 alpha:0.24].CGColor;
    }
    return self;
}

- (void)drawSection:(NSString*)title tint:(UIColor*)tint rect:(CGRect)area ctx:(CGContextRef)ctx {
    NSDictionary* ha = @{
        NSFontAttributeName: [UIFont systemFontOfSize:11.0 weight:UIFontWeightBold],
        NSForegroundColorAttributeName: tint
    };
    [title drawInRect:CGRectMake(area.origin.x, area.origin.y, area.size.width, 16.0) withAttributes:ha];

    CGFloat y = area.origin.y + 20.0;
    CGFloat rowH = 24.0;
    CGFloat gap = 4.0;
    NSDictionary* sa = @{
        NSFontAttributeName: [UIFont systemFontOfSize:10.0 weight:UIFontWeightMedium],
        NSForegroundColorAttributeName: [UIColor colorWithRed:0.655 green:0.612 blue:0.541 alpha:0.85]
    };
    for (int i = 0; i < 5; ++i) {
        CGRect rr = CGRectMake(area.origin.x, y, area.size.width, rowH);
        UIBezierPath* p = [UIBezierPath bezierPathWithRoundedRect:rr cornerRadius:7.0];
        [[UIColor colorWithRed:0.086 green:0.078 blue:0.122 alpha:0.95] setFill];
        [p fill];
        [[tint colorWithAlphaComponent:0.28] setStroke];
        p.lineWidth = 1.0;
        [p stroke];

        NSString* seat = [NSString stringWithFormat:@"Slot %d  ·  -", i + 1];
        [seat drawInRect:CGRectMake(rr.origin.x + 9.0, rr.origin.y + 5.0, rr.size.width - 18.0, 14.0) withAttributes:sa];
        y += rowH + gap;
    }
}

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;

    NSDictionary* wa = @{
        NSFontAttributeName: [UIFont systemFontOfSize:11.0 weight:UIFontWeightSemibold],
        NSForegroundColorAttributeName: [UIColor colorWithRed:0.980 green:0.804 blue:0.392 alpha:0.92]
    };
    [@"Waiting for room data..." drawInRect:CGRectMake(12.0, 8.0, rect.size.width - 24.0, 16.0) withAttributes:wa];

    CGFloat colW = (rect.size.width - 34.0) * 0.5;
    CGFloat topY = 28.0;
    CGFloat colH = rect.size.height - topY - 8.0;
    [self drawSection:@"Team A (0)"
                 tint:[UIColor colorWithRed:0.24 green:0.74 blue:1.0 alpha:1.0]
                 rect:CGRectMake(12.0, topY, colW, colH)
                  ctx:ctx];
    [self drawSection:@"Team B (0)"
                 tint:[UIColor colorWithRed:1.0 green:0.34 blue:0.38 alpha:1.0]
                 rect:CGRectMake(22.0 + colW, topY, colW, colH)
                  ctx:ctx];
}
@end
