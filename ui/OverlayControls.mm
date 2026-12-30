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

@implementation ZBoxPreview
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.backgroundColor = [UIColor colorWithRed:0.067 green:0.059 blue:0.102 alpha:0.96];
        self.layer.cornerRadius = 10.0;
        self.layer.borderWidth = 1.0;
        self.layer.borderColor = [UIColor colorWithRed:0.980 green:0.804 blue:0.392 alpha:0.24].CGColor;
        _lineW = 1.5f;
    }
    return self;
}

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;
    Poseidon::Settings& s = Poseidon::Settings::Shared();
    UIColor* colA = s.ColorForSwatch(_colorA);
    UIColor* colB = s.ColorForSwatch(_colorB);

    if (_previewMode == 0) {
        CGRect box = CGRectInset(CGRectMake(26, 12, 46, rect.size.height - 24), 1, 1);
        [colA setStroke];
        CGContextSetLineWidth(ctx, MAX(0.8f, _lineW));
        CGContextStrokeRect(ctx, box);
        [colB setStroke];
        CGRect box2 = CGRectOffset(box, rect.size.width * 0.5, 0);
        CGContextStrokeRect(ctx, box2);
    } else if (_previewMode == 1) {
        CGFloat bw = (rect.size.width - 40.0) * (s.hpBarW / 100.0);
        CGFloat bh = MAX(2.0f, s.hpBarH);
        CGRect bar = CGRectMake((rect.size.width - bw) * 0.5, CGRectGetMidY(rect) - bh * 0.5, bw, bh);
        [[UIColor colorWithWhite:0 alpha:0.6] setFill];
        CGContextFillRect(ctx, CGRectInset(bar, -1, -1));
        [[UIColor colorWithRed:0.20 green:0.92 blue:0.42 alpha:1.0] setFill];
        CGContextFillRect(ctx, CGRectMake(bar.origin.x, bar.origin.y, bw * 0.72, bh));
    } else {
        NSDictionary* attrs = @{
            NSFontAttributeName: [UIFont boldSystemFontOfSize:MAX(8.0f, s.nameFont)],
            NSForegroundColorAttributeName: colA,
            NSStrokeColorAttributeName: UIColor.blackColor,
            NSStrokeWidthAttributeName: @(-MAX(0.0f, s.nameOutline) * 2.0)
        };
        [@"Layla  12.4m" drawAtPoint:CGPointMake(22, CGRectGetMidY(rect) - 8) withAttributes:attrs];
    }
}
@end

@implementation ZDraftView
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.opaque = NO;
        self.backgroundColor = [UIColor colorWithRed:0.067 green:0.059 blue:0.102 alpha:0.96];
        self.layer.cornerRadius = 10.0;
        self.layer.borderWidth = 1.0;
        self.layer.borderColor = [UIColor colorWithRed:0.980 green:0.804 blue:0.392 alpha:0.24].CGColor;
    }
    return self;
}
@end
