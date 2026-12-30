#import "OverlayControls.h"
#import "PoseidonConfig.h"
#import <QuartzCore/QuartzCore.h>

@implementation ZChip {
    UILabel* _label;
    UIImageView* _icon;
    UIView* _pill;
    UIView* _knob;
    CALayer* _glow;
    BOOL _on;
    BOOL _locked;
    NSString* _title;
    UIColor* _tint;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.layer.cornerRadius = 10.0;
        self.clipsToBounds = NO;
        _tint = [UIColor colorWithRed:0.18 green:0.84 blue:1.0 alpha:1.0];

        _glow = [CALayer layer];
        _glow.cornerRadius = 10.0;
        _glow.shadowRadius = 7.0;
        _glow.shadowOffset = CGSizeZero;
        [self.layer insertSublayer:_glow atIndex:0];

        _icon = [[UIImageView alloc] initWithFrame:CGRectZero];
        _icon.contentMode = UIViewContentModeScaleAspectFit;
        [self addSubview:_icon];

        _label = [[UILabel alloc] initWithFrame:CGRectZero];
        _label.font = [UIFont systemFontOfSize:12.0 weight:UIFontWeightMedium];
        _label.textColor = [UIColor whiteColor];
        _label.lineBreakMode = NSLineBreakByTruncatingTail;
        [self addSubview:_label];

        _pill = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 34, 18)];
        _pill.layer.cornerRadius = 9.0;
        _pill.userInteractionEnabled = NO;
        [self addSubview:_pill];

        _knob = [[UIView alloc] initWithFrame:CGRectMake(2, 2, 14, 14)];
        _knob.layer.cornerRadius = 7.0;
        _knob.backgroundColor = [UIColor whiteColor];
        [_pill addSubview:_knob];

        [self addTarget:self action:@selector(zTapped) forControlEvents:UIControlEventTouchUpInside];
        [self restyleAnimated:NO];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGRect b = self.bounds;
    _glow.frame = b;
    CGFloat pillW = 34.0, pillH = 18.0;
    _pill.frame = CGRectMake(b.size.width - pillW - 8.0, (b.size.height - pillH) * 0.5, pillW, pillH);
    CGFloat labelX = _icon.image ? 28.0 : 10.0;
    _icon.frame = CGRectMake(8.0, (b.size.height - 15.0) * 0.5, 15.0, 15.0);
    _label.frame = CGRectMake(labelX, 0.0, MAX(10.0, _pill.frame.origin.x - labelX - 6.0), b.size.height);
    _knob.frame = CGRectMake(_on ? 18.0 : 2.0, 2.0, 14.0, 14.0);
}

- (void)setTitle:(NSString*)title {
    _title = [title copy];
    _label.text = _title;
}

- (void)setIconKind:(NSString*)iconKind {
    if (@available(iOS 13.0, *)) {
        _icon.image = iconKind.length ? [UIImage systemImageNamed:iconKind] : nil;
        _icon.tintColor = _tint;
    }
    [self setNeedsLayout];
}

- (void)setTint:(UIColor*)tint {
    _tint = tint ?: [UIColor colorWithRed:0.18 green:0.84 blue:1.0 alpha:1.0];
    _icon.tintColor = _tint;
    [self restyleAnimated:NO];
}

- (void)setOn:(BOOL)on { [self setOn:on animated:YES]; }

- (void)setOn:(BOOL)on animated:(BOOL)animated {
    _on = on;
    [self restyleAnimated:animated];
}

- (void)setLocked:(BOOL)locked {
    _locked = locked;
    self.alpha = _locked ? 0.45 : 1.0;
}

- (void)restyleAnimated:(BOOL)animated {
    void (^apply)(void) = ^{
        self.backgroundColor = self->_on
            ? [self->_tint colorWithAlphaComponent:0.18]
            : [UIColor colorWithWhite:1.0 alpha:0.06];
        self.layer.borderWidth = 1.0;
        self.layer.borderColor = self->_on
            ? [self->_tint colorWithAlphaComponent:0.75].CGColor
            : [UIColor colorWithWhite:1.0 alpha:0.12].CGColor;
        self->_pill.backgroundColor = self->_on ? self->_tint : [UIColor colorWithWhite:1.0 alpha:0.20];
        self->_knob.frame = CGRectMake(self->_on ? 18.0 : 2.0, 2.0, 14.0, 14.0);
        self->_glow.shadowColor = self->_on ? self->_tint.CGColor : UIColor.clearColor.CGColor;
        self->_glow.shadowOpacity = self->_on ? 0.55f : 0.0f;
    };
    if (animated) {
        [UIView animateWithDuration:0.16 animations:apply];
    } else {
        apply();
    }
}

- (void)popOn {
    [UIView animateWithDuration:0.10 animations:^{
        self.transform = CGAffineTransformMakeScale(1.03, 1.03);
    } completion:^(BOOL done) {
        [UIView animateWithDuration:0.12 animations:^{
            self.transform = CGAffineTransformIdentity;
        }];
    }];
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.alpha = _locked ? 0.45 : (highlighted ? 0.72 : 1.0);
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
        self.backgroundColor = [UIColor colorWithRed:0.06 green:0.07 blue:0.10 alpha:0.95];
        self.layer.cornerRadius = 10.0;
        self.layer.borderWidth = 1.0;
        self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.10].CGColor;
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
        self.backgroundColor = [UIColor colorWithWhite:0.05 alpha:0.85];
        self.layer.cornerRadius = 10.0;
    }
    return self;
}
@end
