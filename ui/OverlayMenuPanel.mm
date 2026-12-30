#import "OverlayMenuPanel.h"
#import "OverlayControls.h"
#import "OverlayWindow.h"
#import "PoseidonConfig.h"
#import "ZSkinBrowser.h"
#import "GameFeatures.h"
#import <QuartzCore/QuartzCore.h>

namespace Poseidon { namespace AntiCheat { NSArray<NSString*>* TerminalLogs(); } }

static UIColor* PGold(CGFloat a) { return [UIColor colorWithRed:0.980 green:0.804 blue:0.392 alpha:a]; }
static UIColor* PObsidian(CGFloat a) { return [UIColor colorWithRed:0.031 green:0.027 blue:0.059 alpha:a]; }
static UIColor* PCardBg(void) { return [UIColor colorWithRed:0.067 green:0.059 blue:0.102 alpha:0.96]; }
static UIColor* PChipOffBg(void) { return [UIColor colorWithRed:0.086 green:0.078 blue:0.122 alpha:0.96]; }
static UIColor* PIvory(CGFloat a) { return [UIColor colorWithRed:0.984 green:0.949 blue:0.970 alpha:a]; }
static UIColor* PMuted(void) { return [UIColor colorWithRed:0.655 green:0.612 blue:0.541 alpha:0.82]; }
static UIColor* PBronze(CGFloat a) { return [UIColor colorWithRed:0.753 green:0.518 blue:0.216 alpha:a]; }

@interface OverlayMenuPanel () <UITextFieldDelegate>
@end

@implementation OverlayMenuPanel {
    NSString* _pageName[13];
    UIView* _pageView[13];
    UIScrollView* _pageScroll[13];
    float _pageH[13];
    int _pageCount;
    int _curPage;

    UILabel* _menuLocation;
    UIView* _card;
    UIVisualEffectView* _backdrop;
    UIView* _backTint;
    ZNeonFrameView* _neonBorder;
    ZNewYearArt* _newYearArt;
    UIScrollView* _tabSidebar;
    UIView* _tabIndicator;
    UIView* _tabHighlight;
    NSMutableArray<UIButton*>* _tabButtons;

    UIView* _logoBadge;
    UILabel* _headerStatus;

    // 2-column grid layout state inside cards (matches Zetta cardBeginAt:width:columns:)
    UIView* _curBox;
    CGFloat _curBoxStartY;
    CGFloat _gridY;
    int _gridCols;
    int _gridCellIdx;

    // Hero roster controls
    UITextField* _heroSearch;
    UILabel* _heroComboLbl;
    NSMutableArray<UIButton*>* _heroGridButtons;

    ZBoxPreview* _boxPreview;
    UILabel* _terminalLbl;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        _pageCount = 0;
        _curPage = 0;
        _tabButtons = [NSMutableArray array];
        _heroGridButtons = [NSMutableArray array];

        // Exact Zetta outer shell: cornerRadius 17, 1pt gold border (0.34 alpha), obsidian glass
        self.backgroundColor = [UIColor clearColor];
        self.layer.cornerRadius = 17.0;
        self.layer.borderWidth = 1.0;
        self.layer.borderColor = PGold(0.34).CGColor;
        self.clipsToBounds = YES;

        UIBlurEffect* blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark];
        _backdrop = [[UIVisualEffectView alloc] initWithEffect:blur];
        _backdrop.frame = self.bounds;
        _backdrop.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _backdrop.userInteractionEnabled = NO;
        [self addSubview:_backdrop];

        _backTint = [[UIView alloc] initWithFrame:self.bounds];
        _backTint.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _backTint.backgroundColor = PObsidian(0.90);
        [self addSubview:_backTint];

        _newYearArt = [[ZNewYearArt alloc] initWithFrame:self.bounds];
        _newYearArt.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [_backTint addSubview:_newYearArt];

        _neonBorder = [[ZNeonFrameView alloc] initWithFrame:self.bounds];
        _neonBorder.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [_backTint addSubview:_neonBorder];

        // Subtle left-to-right gold gradient header wash + 1.5pt gold divider line (exact Zetta initWithFrame)
        CAGradientLayer* hdrWash = [CAGradientLayer layer];
        hdrWash.frame = CGRectMake(0, 0, frame.size.width, 54.0);
        hdrWash.colors = @[
            (__bridge id)PGold(0.20).CGColor,
            (__bridge id)PBronze(0.08).CGColor,
            (__bridge id)[UIColor clearColor].CGColor
        ];
        hdrWash.locations = @[@0.0, @0.45, @1.0];
        hdrWash.startPoint = CGPointMake(0.0, 0.5);
        hdrWash.endPoint = CGPointMake(1.0, 0.5);
        [_backTint.layer addSublayer:hdrWash];

        CAGradientLayer* hdrLine = [CAGradientLayer layer];
        hdrLine.frame = CGRectMake(0, 52.5, frame.size.width, 1.5);
        hdrLine.colors = @[
            (__bridge id)PGold(0.0).CGColor,
            (__bridge id)PGold(0.85).CGColor,
            (__bridge id)PGold(0.0).CGColor
        ];
        hdrLine.startPoint = CGPointMake(0.0, 0.5);
        hdrLine.endPoint = CGPointMake(1.0, 0.5);
        [_backTint.layer addSublayer:hdrLine];

        [self buildHeader:CGRectMake(0, 0, frame.size.width, 54.0)];

        // Exact Zetta sidebar (width 132pt total zone, scroll x=0..130, y=54..H)
        _tabSidebar = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 54.0, 128.0, frame.size.height - 54.0)];
        _tabSidebar.autoresizingMask = UIViewAutoresizingFlexibleHeight;
        _tabSidebar.showsVerticalScrollIndicator = NO;
        _tabSidebar.alwaysBounceVertical = YES;
        [_backTint addSubview:_tabSidebar];

        // Vertical gold divider between sidebar and content
        UIView* sideSep = [[UIView alloc] initWithFrame:CGRectMake(129.0, 54.0, 1.0, frame.size.height - 54.0)];
        sideSep.autoresizingMask = UIViewAutoresizingFlexibleHeight;
        sideSep.backgroundColor = PGold(0.18);
        [_backTint addSubview:sideSep];

        _tabHighlight = [[UIView alloc] initWithFrame:CGRectMake(9.0, 24.0, 110.0, 28.0)];
        _tabHighlight.backgroundColor = PGold(0.18);
        _tabHighlight.layer.cornerRadius = 7.0;
        _tabHighlight.layer.borderWidth = 1.0;
        _tabHighlight.layer.borderColor = PGold(0.68).CGColor;
        _tabHighlight.userInteractionEnabled = NO;
        [_tabSidebar addSubview:_tabHighlight];

        _tabIndicator = [[UIView alloc] initWithFrame:CGRectMake(8.0, 28.0, 3.0, 20.0)];
        _tabIndicator.backgroundColor = PGold(1.0);
        _tabIndicator.layer.cornerRadius = 1.5;
        _tabIndicator.userInteractionEnabled = NO;
        [_tabSidebar addSubview:_tabIndicator];

        // Exact Zetta content container: x=132, y=54, w=W-132, h=H-54
        _card = [[UIView alloc] initWithFrame:CGRectMake(132.0, 54.0, frame.size.width - 132.0, frame.size.height - 54.0)];
        _card.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _card.backgroundColor = [UIColor clearColor];
        _card.clipsToBounds = YES;
        [_backTint addSubview:_card];

        UIPanGestureRecognizer* drag = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(dragMenu:)];
        [self addGestureRecognizer:drag];

        [self buildAllPages];
        [self layoutSidebarTabs];
        [self showPage:0];
    }
    return self;
}

- (void)buildHeader:(CGRect)rect {
    // Logo emblem (x=16, y=11, 32x32, cornerRadius=9, obsidian bg, 1pt bronze-gold border 0.9)
    _logoBadge = [[UIView alloc] initWithFrame:CGRectMake(16.0, 11.0, 32.0, 32.0)];
    _logoBadge.layer.cornerRadius = 9.0;
    _logoBadge.clipsToBounds = YES;
    _logoBadge.backgroundColor = PObsidian(1.0);
    _logoBadge.layer.borderWidth = 1.0;
    _logoBadge.layer.borderColor = PBronze(0.9).CGColor;
    [_backTint addSubview:_logoBadge];

    UILabel* emblem = [[UILabel alloc] initWithFrame:_logoBadge.bounds];
    emblem.text = @"Ψ";
    emblem.textAlignment = NSTextAlignmentCenter;
    emblem.font = [UIFont boldSystemFontOfSize:17.0];
    emblem.textColor = PGold(1.0);
    [_logoBadge addSubview:emblem];

    // Title
    UILabel* brand = [[UILabel alloc] initWithFrame:CGRectMake(58.0, 10.0, 170.0, 18.0)];
    brand.text = @"0xPOSEIDON";
    brand.font = [UIFont systemFontOfSize:14.0 weight:UIFontWeightHeavy];
    brand.textColor = PIvory(1.0);
    [_backTint addSubview:brand];

    // Location & version subtitle
    _menuLocation = [[UILabel alloc] initWithFrame:CGRectMake(58.0, 29.0, 210.0, 14.0)];
    _menuLocation.text = @"HOME";
    _menuLocation.font = [UIFont systemFontOfSize:10.0 weight:UIFontWeightMedium];
    _menuLocation.textColor = PMuted();
    [_backTint addSubview:_menuLocation];

    _headerStatus = [[UILabel alloc] initWithFrame:CGRectMake(rect.size.width - 220.0, 18.0, 162.0, 18.0)];
    _headerStatus.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    _headerStatus.text = @"FULL  ·  0xposeidon v1.0";
    _headerStatus.textAlignment = NSTextAlignmentRight;
    _headerStatus.font = [UIFont systemFontOfSize:10.0 weight:UIFontWeightSemibold];
    _headerStatus.textColor = PGold(0.92);
    [_backTint addSubview:_headerStatus];

    // Close button (gold circle pill at right, cornerRadius=15, 30x30)
    UIButton* closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    closeBtn.frame = CGRectMake(rect.size.width - 46.0, 12.0, 30.0, 30.0);
    closeBtn.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    closeBtn.backgroundColor = PGold(0.10);
    closeBtn.layer.cornerRadius = 15.0;
    closeBtn.layer.borderWidth = 1.0;
    closeBtn.layer.borderColor = PGold(0.38).CGColor;
    closeBtn.tintColor = PGold(1.0);
    [closeBtn setTitle:@"X" forState:UIControlStateNormal];
    [closeBtn setTitleColor:PGold(1.0) forState:UIControlStateNormal];
    closeBtn.titleLabel.font = [UIFont boldSystemFontOfSize:14.0];
    if (@available(iOS 13.0, *)) {
        UIImageSymbolConfiguration* cfg = [UIImageSymbolConfiguration configurationWithPointSize:13.0 weight:UIImageSymbolWeightBold];
        UIImage* xm = [UIImage systemImageNamed:@"xmark" withConfiguration:cfg];
        if (xm) {
            [closeBtn setImage:xm forState:UIControlStateNormal];
            [closeBtn setTitle:@"" forState:UIControlStateNormal];
        }
    }
    [closeBtn addTarget:self action:@selector(closeMenu) forControlEvents:UIControlEventTouchUpInside];
    [_backTint addSubview:closeBtn];
}

// --- Page / Box / 2-Col Card Builders matching Zetta's exact geometry ---
- (int)beginPageNamed:(const char*)name title:(NSString*)title subtitle:(NSString*)subtitle {
    if (_pageCount >= 13) return _pageCount - 1;
    int idx = _pageCount++;
    _pageName[idx] = [NSString stringWithUTF8String:name];

    UIScrollView* sv = [[UIScrollView alloc] initWithFrame:_card.bounds];
    sv.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    sv.showsVerticalScrollIndicator = YES;
    sv.hidden = YES;
    [_card addSubview:sv];

    UIView* content = [[UIView alloc] initWithFrame:CGRectMake(0, 0, _card.bounds.size.width, 400)];
    content.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [sv addSubview:content];

    _pageScroll[idx] = sv;
    _pageView[idx] = content;

    CGFloat y = 10.0;
    y = [self addPageHero:title subtitle:subtitle on:content at:y width:_card.bounds.size.width];
    _pageH[idx] = y;
    return idx;
}

- (void)finishPage:(int)idx {
    UIView* content = _pageView[idx];
    UIScrollView* sv = _pageScroll[idx];
    CGFloat h = MAX(_pageH[idx] + 14.0, sv.bounds.size.height);
    content.frame = CGRectMake(0, 0, _card.bounds.size.width, h);
    sv.contentSize = CGSizeMake(_card.bounds.size.width, h);
}

- (CGFloat)addPageHero:(NSString*)title subtitle:(NSString*)sub on:(UIView*)parent at:(CGFloat)y width:(CGFloat)w {
    UILabel* t = [[UILabel alloc] initWithFrame:CGRectMake(14, y, w - 28, 21)];
    t.text = title;
    t.font = [UIFont boldSystemFontOfSize:16.0];
    t.textColor = PIvory(1.0);
    [parent addSubview:t];

    UILabel* s = [[UILabel alloc] initWithFrame:CGRectMake(14, y + 20, w - 28, 15)];
    s.text = sub;
    s.font = [UIFont systemFontOfSize:10.5 weight:UIFontWeightMedium];
    s.textColor = PMuted();
    [parent addSubview:s];
    return y + 42.0;
}

- (CGFloat)addSectionHeader:(NSString*)hdr on:(UIView*)parent at:(CGFloat)y width:(CGFloat)w {
    UILabel* l = [[UILabel alloc] initWithFrame:CGRectMake(14, y + 4, w - 28, 15)];
    l.text = hdr.uppercaseString;
    l.font = [UIFont systemFontOfSize:9.5 weight:UIFontWeightBold];
    l.textColor = PGold(0.90);
    [parent addSubview:l];
    return y + 22.0;
}

// Section Card Box (cornerRadius 12, PCardBg 0.067/0.059/0.102/0.96, 1pt gold border 0.24)
- (void)cardBeginOn:(UIView*)parent at:(CGFloat)y width:(CGFloat)w columns:(int)cols {
    _curBoxStartY = y;
    _gridCols = MAX(1, cols);
    _gridCellIdx = 0;
    _curBox = [[UIView alloc] initWithFrame:CGRectMake(12.0, y, w - 24.0, 40.0)];
    _curBox.backgroundColor = PCardBg();
    _curBox.layer.cornerRadius = 12.0;
    _curBox.layer.borderWidth = 1.0;
    _curBox.layer.borderColor = PGold(0.24).CGColor;
    _curBox.clipsToBounds = YES;
    [parent addSubview:_curBox];
    _gridY = 10.0;
}

- (CGFloat)cardEnd {
    if (!_curBox) return _curBoxStartY;
    if (_gridCellIdx % _gridCols != 0) {
        _gridY += 40.0;
    }
    CGFloat totalH = MAX(32.0, _gridY + 6.0);
    CGRect f = _curBox.frame;
    f.size.height = totalH;
    _curBox.frame = f;
    _curBox = nil;
    return _curBoxStartY + totalH + 10.0;
}

- (void)cardAddChip:(NSString*)title icon:(NSString*)icon on:(BOOL)on tag:(NSInteger)tag action:(SEL)sel {
    if (!_curBox) return;
    CGFloat innerW = _curBox.bounds.size.width - 20.0;
    CGFloat gap = 8.0;
    CGFloat cellW = (_gridCols == 2) ? (innerW - gap) * 0.5 : innerW;
    int col = _gridCellIdx % _gridCols;
    CGFloat cx = 10.0 + col * (cellW + gap);

    ZChip* chip = [[ZChip alloc] initWithFrame:CGRectMake(cx, _gridY, cellW, 34.0)];
    chip.tag = tag;
    [chip setTitle:title];
    if (icon.length) [chip setIconKind:icon];
    [chip setTint:PGold(1.0)];
    [chip setOn:on animated:NO];
    [chip addTarget:self action:sel forControlEvents:UIControlEventValueChanged];
    [_curBox addSubview:chip];

    ++_gridCellIdx;
    if (_gridCellIdx % _gridCols == 0) {
        _gridY += 40.0;
    }
}

- (void)cardAddSlider:(NSString*)title value:(float)val min:(float)mn max:(float)mx fmt:(NSString*)fmt tag:(NSInteger)tag action:(SEL)sel {
    if (!_curBox) return;
    if (_gridCellIdx % _gridCols != 0) { _gridY += 40.0; _gridCellIdx = 0; }
    CGFloat innerW = _curBox.bounds.size.width - 20.0;

    UILabel* lbl = [[UILabel alloc] initWithFrame:CGRectMake(10.0, _gridY, innerW, 16.0)];
    lbl.tag = tag + 5000;
    lbl.font = [UIFont systemFontOfSize:11.0 weight:UIFontWeightSemibold];
    lbl.textColor = PIvory(0.95);
    lbl.text = [NSString stringWithFormat:@"%@: %@", title, [NSString stringWithFormat:fmt, val]];
    [_curBox addSubview:lbl];

    UISlider* sl = [[UISlider alloc] initWithFrame:CGRectMake(10.0, _gridY + 16.0, innerW, 24.0)];
    sl.minimumValue = mn;
    sl.maximumValue = mx;
    sl.value = val;
    sl.tag = tag;
    sl.minimumTrackTintColor = PGold(1.0);
    sl.maximumTrackTintColor = [UIColor colorWithWhite:1.0 alpha:0.16];
    sl.thumbTintColor = PIvory(1.0);
    [sl addTarget:self action:sel forControlEvents:UIControlEventValueChanged];
    [_curBox addSubview:sl];
    _gridY += 44.0;
}

- (void)cardAddButton:(NSString*)title icon:(NSString*)icon filled:(BOOL)filled tag:(NSInteger)tag action:(SEL)sel {
    if (!_curBox) return;
    if (_gridCellIdx % _gridCols != 0) { _gridY += 40.0; _gridCellIdx = 0; }
    CGFloat innerW = _curBox.bounds.size.width - 20.0;

    UIButton* btn = [UIButton buttonWithType:UIButtonTypeSystem];
    btn.frame = CGRectMake(10.0, _gridY, innerW, 34.0);
    btn.tag = tag;
    btn.layer.cornerRadius = 8.0;
    btn.clipsToBounds = YES;
    btn.titleLabel.font = [UIFont systemFontOfSize:12.0 weight:UIFontWeightSemibold];
    [btn setTitle:title forState:UIControlStateNormal];

    if (filled) {
        btn.backgroundColor = PGold(0.20);
        btn.layer.borderWidth = 1.5;
        btn.layer.borderColor = PGold(0.85).CGColor;
        [btn setTitleColor:PIvory(1.0) forState:UIControlStateNormal];
        btn.tintColor = PGold(1.0);
    } else {
        btn.backgroundColor = PChipOffBg();
        btn.layer.borderWidth = 1.0;
        btn.layer.borderColor = PGold(0.24).CGColor;
        [btn setTitleColor:[UIColor colorWithRed:0.902 green:0.875 blue:0.808 alpha:0.92] forState:UIControlStateNormal];
        btn.tintColor = PMuted();
    }

    // Chevron right on navigation/action tiles matching Zetta drill tiles
    if (icon.length) {
        if (@available(iOS 13.0, *)) {
            UIImageView* chev = [[UIImageView alloc] initWithFrame:CGRectMake(innerW - 21.0, 10.0, 14.0, 14.0)];
            chev.contentMode = UIViewContentModeScaleAspectFit;
            chev.image = [UIImage systemImageNamed:@"chevron.right"];
            chev.tintColor = PGold(0.75);
            chev.userInteractionEnabled = NO;
            [btn addSubview:chev];
        }
    }

    [btn addTarget:self action:sel forControlEvents:UIControlEventTouchUpInside];
    [_curBox addSubview:btn];
    _gridY += 40.0;
}

- (void)cardAddSwatches:(int)selected tagBase:(NSInteger)tagBase action:(SEL)sel {
    if (!_curBox) return;
    if (_gridCellIdx % _gridCols != 0) { _gridY += 40.0; _gridCellIdx = 0; }
    NSArray<UIColor*>* pal = Poseidon::Settings::SwatchPalette();
    CGFloat sz = 22.0, gap = 8.0;
    for (int i = 0; i < (int)pal.count; ++i) {
        UIButton* b = [UIButton buttonWithType:UIButtonTypeCustom];
        b.frame = CGRectMake(10.0 + i * (sz + gap), _gridY, sz, sz);
        b.backgroundColor = pal[i];
        b.layer.cornerRadius = sz * 0.5;
        b.layer.borderWidth = (i == selected) ? 2.2 : 0.8;
        b.layer.borderColor = (i == selected) ? PGold(1.0).CGColor : [UIColor colorWithWhite:1 alpha:0.28].CGColor;
        b.tag = tagBase + i;
        [b addTarget:self action:sel forControlEvents:UIControlEventTouchUpInside];
        [_curBox addSubview:b];
    }
    _gridY += 30.0;
}

- (void)buildAllPages {
    Poseidon::Settings& s = Poseidon::Settings::Shared();
    CGFloat w = _card.bounds.size.width;

    // 0: HOME
    int pHome = [self beginPageNamed:"HOME" title:@"Quick access" subtitle:@"Menu and device settings"];
    CGFloat y = _pageH[pHome];
    [self cardBeginOn:_pageView[pHome] at:y width:w columns:2];
    [self cardAddChip:@"ESP Master" icon:@"eye" on:s.espMaster tag:100 action:@selector(switchChanged:)];
    [self cardAddChip:@"Drone view" icon:@"speed" on:s.droneView tag:101 action:@selector(droneToggled:)];
    [self cardAddChip:@"Skill cooldowns" icon:@"auto" on:s.skillCooldowns tag:102 action:@selector(switchChanged:)];
    [self cardAddChip:@"Radar" icon:@"target" on:s.radarOn tag:300 action:@selector(switchChanged:)];
    [self cardAddButton:@"TERMINAL - bypass log" icon:@"shield" filled:YES tag:103 action:@selector(terminalTapped:)];
    [self cardAddButton:@"Close menu" icon:@"close" filled:NO tag:104 action:@selector(closeMenu)];
    y = [self cardEnd];

    [self cardBeginOn:_pageView[pHome] at:y width:w columns:1];
    _terminalLbl = [[UILabel alloc] initWithFrame:CGRectMake(10, _gridY, w - 44, 86)];
    _terminalLbl.numberOfLines = 0;
    _terminalLbl.font = [UIFont monospacedSystemFontOfSize:9.5 weight:UIFontWeightRegular];
    _terminalLbl.textColor = PGold(0.92);
    _terminalLbl.text = [[Poseidon::AntiCheat::TerminalLogs() valueForKey:@"description"] componentsJoinedByString:@"\n"];
    [_curBox addSubview:_terminalLbl];
    _gridY += 90.0;
    y = [self cardEnd];
    _pageH[pHome] = y; [self finishPage:pHome];

    // 1: VISION
    int pVis = [self beginPageNamed:"VISION" title:@"Vision" subtitle:@"what you see in the match"];
    y = _pageH[pVis];
    y = [self addSectionHeader:@"esp features" on:_pageView[pVis] at:y width:w];
    [self cardBeginOn:_pageView[pVis] at:y width:w columns:2];
    [self cardAddChip:@"Enemy boxes" icon:@"eye" on:s.enemyBoxes tag:200 action:@selector(switchChanged:)];
    [self cardAddChip:@"Hero names" icon:@"hero" on:s.heroNames tag:201 action:@selector(switchChanged:)];
    [self cardAddChip:@"HP bars" icon:@"auto" on:s.hpBars tag:202 action:@selector(switchChanged:)];
    [self cardAddChip:@"Distance" icon:@"target" on:s.distanceText tag:203 action:@selector(switchChanged:)];
    [self cardAddChip:@"ESP lines" icon:@"eye" on:s.espLines tag:204 action:@selector(switchChanged:)];
    [self cardAddChip:@"Wall rays 6m" icon:@"eye" on:s.wallRays6m tag:205 action:@selector(switchChanged:)];
    [self cardAddChip:@"Wall map (full)" icon:@"eye" on:s.wallMapFull tag:206 action:@selector(switchChanged:)];
    [self cardAddChip:@"Nana passive" icon:@"hero" on:s.nanaPassive tag:207 action:@selector(switchChanged:)];
    [self cardAddChip:@"Teammate boxes" icon:@"hero" on:s.teammateBoxes tag:208 action:@selector(switchChanged:)];
    y = [self cardEnd];

    y = [self addSectionHeader:@"esp style" on:_pageView[pVis] at:y width:w];
    [self cardBeginOn:_pageView[pVis] at:y width:w columns:1];
    _boxPreview = [[ZBoxPreview alloc] initWithFrame:CGRectMake(10, _gridY, w - 44, 56)];
    [_curBox addSubview:_boxPreview];
    _gridY += 62.0;
    [self cardAddSlider:@"Box thickness" value:s.boxThickness min:0.5f max:5.0f fmt:@"%.1f pt" tag:220 action:@selector(boxThickChanged:)];
    [self cardAddSlider:@"Zoom out" value:s.droneZoom min:1.0f max:2.2f fmt:@"%.2fx" tag:221 action:@selector(droneZoom:)];
    [self cardAddSwatches:s.enemyColorIdx tagBase:250 action:@selector(enemyColorTapped:)];
    y = [self cardEnd];
    _pageH[pVis] = y; [self finishPage:pVis];

    // 2: MAP
    int pMap = [self beginPageNamed:"MAP" title:@"Radar & Monsters" subtitle:@"Lord, Turtle and camps"];
    y = _pageH[pMap];
    [self cardBeginOn:_pageView[pMap] at:y width:w columns:2];
    [self cardAddChip:@"Radar" icon:@"target" on:s.radarOn tag:300 action:@selector(switchChanged:)];
    [self cardAddChip:@"Show teammates" icon:@"hero" on:s.radarTeammates tag:301 action:@selector(switchChanged:)];
    [self cardAddChip:@"Lane minions" icon:@"target" on:s.radarLaneMinions tag:302 action:@selector(switchChanged:)];
    [self cardAddChip:@"Lord and Turtle" icon:@"eye" on:s.lordTurtle tag:303 action:@selector(switchChanged:)];
    [self cardAddChip:@"Jungle camps" icon:@"eye" on:s.jungleCamps tag:304 action:@selector(switchChanged:)];
    [self cardAddChip:@"Through fog" icon:@"eye" on:s.monstersThroughFog tag:305 action:@selector(switchChanged:)];
    [self cardAddChip:@"Camp respawn timer" icon:@"speed" on:s.campRespawnTimer tag:306 action:@selector(switchChanged:)];
    [self cardAddButton:@"Radar side: auto" icon:@"refresh" filled:NO tag:310 action:@selector(radarFlipTapped:)];
    y = [self cardEnd];
    _pageH[pMap] = y; [self finishPage:pMap];

    // 3: AIM
    int pAim = [self beginPageNamed:"AIM" title:@"Aim help" subtitle:@"target selection and lead"];
    y = _pageH[pAim];
    [self cardBeginOn:_pageView[pAim] at:y width:w columns:2];
    [self cardAddChip:@"Aimbot" icon:@"target" on:s.aimbotOn tag:400 action:@selector(aimbotToggle:)];
    [self cardAddChip:@"Prediction reticle" icon:@"eye" on:s.predictionReticle tag:401 action:@selector(switchChanged:)];
    [self cardAddButton:[NSString stringWithFormat:@"Target: %s", Poseidon::PriorityTitle(s.aimPriority)]
                    icon:@"target" filled:YES tag:402 action:@selector(aimbotPriority:)];
    [self cardAddSlider:@"Aim speed" value:s.aimSpeed min:2.0f max:30.0f fmt:@"%.0f" tag:410 action:@selector(aimbotSpeed:)];
    [self cardAddSlider:@"Distance" value:s.aimDistance min:5.0f max:30.0f fmt:@"%.0f" tag:411 action:@selector(aimbotDistance:)];
    [self cardAddSlider:@"Lead multiplier" value:s.aimLeadMul min:0.2f max:2.0f fmt:@"%.2fx" tag:412 action:@selector(aimLeadMulChanged:)];
    y = [self cardEnd];
    _pageH[pAim] = y; [self finishPage:pAim];

    // 4: SKILLSHOT
    int pSS = [self beginPageNamed:"SKILLSHOT" title:@"Auto aim" subtitle:@"Franco hook / Selena arrow"];
    y = _pageH[pSS];
    [self cardBeginOn:_pageView[pSS] at:y width:w columns:2];
    [self cardAddChip:@"Skillshot auto aim" icon:@"target" on:s.skillshotAimOn tag:500 action:@selector(switchChanged:)];
    [self cardAddChip:@"Remember dodgers" icon:@"auto" on:s.hookRememberDodgers tag:501 action:@selector(switchChanged:)];
    [self cardAddSlider:@"Range" value:s.hookRange min:5.0f max:25.0f fmt:@"%.0f" tag:502 action:@selector(hookRangeChanged:)];
    [self cardAddSlider:@"Projectile speed" value:s.hookSpeed min:5.0f max:35.0f fmt:@"%.0f" tag:503 action:@selector(hookSpeedChanged:)];
    y = [self cardEnd];
    _pageH[pSS] = y; [self finishPage:pSS];

    // 5: AUTOMATION
    int pAuto = [self beginPageNamed:"AUTOMATION" title:@"Automation" subtitle:@"the mod takes the controls"];
    y = _pageH[pAuto];
    [self cardBeginOn:_pageView[pAuto] at:y width:w columns:2];
    [self cardAddChip:@"Auto spell" icon:@"auto" on:s.autoSpell tag:600 action:@selector(switchChanged:)];
    [self cardAddChip:@"Auto retribution" icon:@"auto" on:s.autoRetrib tag:601 action:@selector(switchChanged:)];
    [self cardAddChip:@"Lord / Turtle" icon:@"target" on:s.retribLord tag:602 action:@selector(switchChanged:)];
    [self cardAddChip:@"Blue / Red buff" icon:@"target" on:s.retribBlueBuff tag:603 action:@selector(switchChanged:)];
    [self cardAddChip:@"Auto retreat (Beta)" icon:@"shield" on:s.autoRetreat tag:604 action:@selector(switchChanged:)];
    [self cardAddChip:@"Auto lane (Beta)" icon:@"auto" on:s.autoLane tag:605 action:@selector(switchChanged:)];
    [self cardAddChip:@"Auto farm (Beta)" icon:@"auto" on:s.autoFarm tag:606 action:@selector(switchChanged:)];
    [self cardAddChip:@"0xPOSEIDON Farm" icon:@"auto" on:s.autoFarmHarvest tag:607 action:@selector(switchChanged:)];
    [self cardAddSlider:@"Retribution lethal margin" value:s.retribMargin min:0.90f max:1.30f fmt:@"%.2f" tag:610 action:@selector(retribMarginChanged:)];
    y = [self cardEnd];
    _pageH[pAuto] = y; [self finishPage:pAuto];

    // 6: HEROES
    int pHero = [self beginPageNamed:"HEROES" title:@"Heroes" subtitle:@"combos and tuning for every hero"];
    y = _pageH[pHero];
    [self cardBeginOn:_pageView[pHero] at:y width:w columns:1];
    _heroSearch = [[UITextField alloc] initWithFrame:CGRectMake(10, _gridY, w - 44, 30)];
    _heroSearch.placeholder = @"Search heroes...";
    _heroSearch.textColor = PIvory(1.0);
    _heroSearch.backgroundColor = PChipOffBg();
    _heroSearch.layer.cornerRadius = 8.0;
    _heroSearch.layer.borderWidth = 1.0;
    _heroSearch.layer.borderColor = PGold(0.24).CGColor;
    _heroSearch.font = [UIFont systemFontOfSize:12.0];
    _heroSearch.delegate = self;
    [_heroSearch addTarget:self action:@selector(heroSearchChanged:) forControlEvents:UIControlEventEditingChanged];
    [_curBox addSubview:_heroSearch];
    _gridY += 36.0;

    _heroComboLbl = [[UILabel alloc] initWithFrame:CGRectMake(10, _gridY, w - 44, 20)];
    _heroComboLbl.font = [UIFont systemFontOfSize:11.0 weight:UIFontWeightSemibold];
    _heroComboLbl.textColor = PGold(1.0);
    _heroComboLbl.text = @"Select a hero below";
    [_curBox addSubview:_heroComboLbl];
    _gridY += 24.0;

    CGFloat bx = 10.0;
    CGFloat maxInnerX = w - 34.0;
    for (const auto& h : Poseidon::Features::HeroCatalog()) {
        if (bx + 92.0 > maxInnerX) { bx = 10.0; _gridY += 34.0; }
        UIButton* hb = [UIButton buttonWithType:UIButtonTypeSystem];
        hb.frame = CGRectMake(bx, _gridY, 86.0, 28.0);
        hb.tag = h.heroId;
        hb.backgroundColor = PChipOffBg();
        hb.layer.cornerRadius = 7.0;
        hb.layer.borderWidth = 1.0;
        hb.layer.borderColor = PGold(0.22).CGColor;
        hb.titleLabel.font = [UIFont systemFontOfSize:11.0 weight:UIFontWeightSemibold];
        [hb setTitle:[NSString stringWithUTF8String:h.name] forState:UIControlStateNormal];
        [hb setTitleColor:PIvory(0.95) forState:UIControlStateNormal];
        [hb addTarget:self action:@selector(heroPickTapped:) forControlEvents:UIControlEventTouchUpInside];
        [_curBox addSubview:hb];
        [_heroGridButtons addObject:hb];
        bx += 92.0;
    }
    _gridY += 38.0;
    [self cardAddButton:@"Save hero profile" icon:@"save" filled:YES tag:701 action:@selector(heroProfSaveTapped:)];
    [self cardAddButton:@"Clear hero profile" icon:@"delete" filled:NO tag:702 action:@selector(heroProfClearTapped:)];
    y = [self cardEnd];
    _pageH[pHero] = y; [self finishPage:pHero];

    // 7: COMBO
    int pCombo = [self beginPageNamed:"COMBO" title:@"Combo" subtitle:@"combo behaviour and lock mode"];
    y = _pageH[pCombo];
    [self cardBeginOn:_pageView[pCombo] at:y width:w columns:2];
    [self cardAddChip:@"Enable combo" icon:@"auto" on:s.comboEnabled tag:800 action:@selector(switchChanged:)];
    [self cardAddChip:@"Fast combo" icon:@"speed" on:s.fastCombo tag:801 action:@selector(switchChanged:)];
    [self cardAddChip:@"Hard focus" icon:@"target" on:s.hardFocus tag:802 action:@selector(switchChanged:)];
    [self cardAddChip:@"ULT in combo" icon:@"auto" on:s.ultInCombo tag:803 action:@selector(switchChanged:)];
    [self cardAddChip:@"Ignore invisible" icon:@"eye" on:s.ignoreInvisible tag:804 action:@selector(switchChanged:)];
    [self cardAddChip:@"Arrange button" icon:@"settings" on:s.comboArrange tag:805 action:@selector(comboArrangeToggle:)];
    [self cardAddSlider:@"Combo delay" value:s.comboGapMul min:0.3f max:2.0f fmt:@"%.2fx" tag:810 action:@selector(comboGapMulChanged:)];
    [self cardAddSlider:@"Button size" value:s.comboSize min:32.0f max:76.0f fmt:@"%.0f" tag:811 action:@selector(comboSizeChanged:)];
    y = [self cardEnd];
    _pageH[pCombo] = y; [self finishPage:pCombo];

    // 8: ITEMS
    int pItems = [self beginPageNamed:"ITEMS" title:@"Panic items" subtitle:@"Auto sell and buy (Immortality -> Winter -> Rose Gold)"];
    y = _pageH[pItems];
    [self cardBeginOn:_pageView[pItems] at:y width:w columns:1];
    [self cardAddChip:@"Auto sell and buy" icon:@"auto" on:s.panicItems tag:900 action:@selector(switchChanged:)];
    [self cardAddSlider:@"Trigger at HP" value:s.panicHpPct min:5.0f max:60.0f fmt:@"%.0f%%" tag:901 action:@selector(panicHpChanged:)];
    y = [self cardEnd];
    _pageH[pItems] = y; [self finishPage:pItems];

    // 9: SYSTEM
    int pSys = [self beginPageNamed:"SYSTEM" title:@"System" subtitle:@"app, account and device"];
    y = _pageH[pSys];
    [self cardBeginOn:_pageView[pSys] at:y width:w columns:2];
    [self cardAddChip:@"Force high FPS" icon:@"speed" on:s.forceHighFps tag:1000 action:@selector(switchChanged:)];
    [self cardAddChip:@"Show FPS counter" icon:@"device" on:s.showFpsCounter tag:1001 action:@selector(switchChanged:)];
    [self cardAddChip:@"Streamer mode" icon:@"shield" on:s.streamerMode tag:1003 action:@selector(switchChanged:)];
    [self cardAddChip:@"Hide from capture" icon:@"shield" on:s.hideFromCapture tag:1004 action:@selector(switchChanged:)];
    [self cardAddChip:@"Lag switch" icon:@"speed" on:s.lagSwitchOn tag:1005 action:@selector(lagSwitchToggled:)];
    [self cardAddButton:[NSString stringWithFormat:@"Target: %d FPS", s.fpsTarget] icon:@"speed" filled:NO tag:1002 action:@selector(fpsTargetTapped:)];
    [self cardAddButton:@"Browse skins and images" icon:@"image" filled:YES tag:1010 action:@selector(skinCatalogTapped:)];
    [self cardAddButton:@"Menu language" icon:@"language" filled:NO tag:1011 action:@selector(langChanged:)];
    [self cardAddButton:@"FORCE LOGOUT + WIPE ALL DATA" icon:@"delete" filled:NO tag:1012 action:@selector(wipeAccountTapped:)];
    y = [self cardEnd];
    _pageH[pSys] = y; [self finishPage:pSys];

    // 10: FANNY
    int pFan = [self beginPageNamed:"FANNY" title:@"Fanny Cable" subtitle:@"wall ray planner and flight recorder"];
    y = _pageH[pFan];
    [self cardBeginOn:_pageView[pFan] at:y width:w columns:1];
    [self cardAddChip:@"Cable FAB" icon:@"auto" on:s.crFabOn tag:1100 action:@selector(crFabToggle:)];
    [self cardAddSlider:@"Cable reach" value:s.fnReach min:5.0f max:18.0f fmt:@"%.1f" tag:1101 action:@selector(fnReachChanged:)];
    [self cardAddButton:@"Probe walls" icon:@"target" filled:YES tag:1102 action:@selector(fnProbeWalls:)];
    y = [self cardEnd];
    _pageH[pFan] = y; [self finishPage:pFan];

    // 11: DRAFT
    int pDraft = [self beginPageNamed:"DRAFT" title:@"Room Info" subtitle:@"Who is picking"];
    y = _pageH[pDraft];
    [self cardBeginOn:_pageView[pDraft] at:y width:w columns:1];
    [self cardAddChip:@"Draw on game screen" icon:@"eye" on:s.draftDrawOnScreen tag:1200 action:@selector(switchChanged:)];
    y = [self cardEnd];
    _pageH[pDraft] = y; [self finishPage:pDraft];

    // 12: LOBBY
    int pLobby = [self beginPageNamed:"LOBBY" title:@"Lobby & Friends" subtitle:@"utilities outside match"];
    y = _pageH[pLobby];
    [self cardBeginOn:_pageView[pLobby] at:y width:w columns:1];
    [self cardAddButton:@"0xposeidon v1.0" icon:@"settings" filled:NO tag:1300 action:@selector(aboutBuildTapped:)];
    y = [self cardEnd];
    _pageH[pLobby] = y; [self finishPage:pLobby];
}

- (void)layoutSidebarTabs {
    UILabel* modLbl = [[UILabel alloc] initWithFrame:CGRectMake(16.0, 6.0, 96.0, 12.0)];
    modLbl.font = [UIFont systemFontOfSize:8.5 weight:UIFontWeightBold];
    modLbl.textColor = PMuted();
    modLbl.attributedText = [[NSAttributedString alloc] initWithString:@"MODULES"
                                                            attributes:@{NSKernAttributeName: @1.2}];
    [_tabSidebar addSubview:modLbl];

    CGFloat y = 24.0;
    for (int i = 0; i < _pageCount; ++i) {
        UIButton* b = [UIButton buttonWithType:UIButtonTypeSystem];
        b.frame = CGRectMake(9.0, y, 110.0, 28.0);
        b.tag = i;
        b.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        b.titleLabel.font = [UIFont systemFontOfSize:10.0 weight:UIFontWeightBold];
        [b setTitle:[@"   " stringByAppendingString:_pageName[i]] forState:UIControlStateNormal];
        [b setTitleColor:PMuted() forState:UIControlStateNormal];
        [b addTarget:self action:@selector(tabTapped:) forControlEvents:UIControlEventTouchUpInside];
        [_tabSidebar addSubview:b];
        [_tabButtons addObject:b];
        y += 31.0;
    }
    _tabSidebar.contentSize = CGSizeMake(128.0, y + 10.0);
}

- (void)showPage:(int)idx {
    if (idx < 0 || idx >= _pageCount) return;
    _curPage = idx;
    for (int i = 0; i < _pageCount; ++i) {
        _pageScroll[i].hidden = (i != idx);
        UIButton* b = _tabButtons[i];
        [b setTitleColor:(i == idx) ? PIvory(1.0) : PMuted() forState:UIControlStateNormal];
        if (i == idx) {
            [UIView animateWithDuration:0.18 animations:^{
                self->_tabHighlight.frame = b.frame;
                self->_tabIndicator.frame = CGRectMake(8.0, b.frame.origin.y + 4.0, 3.0, 20.0);
            }];
            [_tabSidebar scrollRectToVisible:CGRectInset(b.frame, 0, -10) animated:YES];
        }
    }
    _menuLocation.text = _pageName[idx];
}

- (void)tabTapped:(UIButton*)sender { [self showPage:(int)sender.tag]; }

- (void)closeMenu { self.hidden = YES; }

- (void)refitForScreen {
    if (!self.superview) return;
    CGRect sb = self.superview.bounds;
    CGFloat pw = MIN(sb.size.width - 24.0, 640.0);
    CGFloat ph = MIN(sb.size.height - 28.0, 344.0);
    self.frame = CGRectMake((sb.size.width - pw) * 0.5, (sb.size.height - ph) * 0.5, pw, ph);
    [_neonBorder setNeedsDisplay];
}

- (void)dragMenu:(UIPanGestureRecognizer*)gr {
    CGPoint delta = [gr translationInView:self.superview];
    self.center = CGPointMake(self.center.x + delta.x, self.center.y + delta.y);
    [gr setTranslation:CGPointZero inView:self.superview];
}

- (void)switchChanged:(ZChip*)chip {
    Poseidon::Settings& s = Poseidon::Settings::Shared();
    BOOL on = [chip isOn];
    switch (chip.tag) {
        case 100: s.espMaster = on; break;
        case 102: s.skillCooldowns = on; break;
        case 200: s.enemyBoxes = on; break;
        case 201: s.heroNames = on; break;
        case 202: s.hpBars = on; break;
        case 203: s.distanceText = on; break;
        case 204: s.espLines = on; break;
        case 205: s.wallRays6m = on; break;
        case 206: s.wallMapFull = on; break;
        case 207: s.nanaPassive = on; break;
        case 208: s.teammateBoxes = on; break;
        case 300: s.radarOn = on; break;
        case 301: s.radarTeammates = on; break;
        case 302: s.radarLaneMinions = on; break;
        case 303: s.lordTurtle = on; break;
        case 304: s.jungleCamps = on; break;
        case 305: s.monstersThroughFog = on; break;
        case 306: s.campRespawnTimer = on; break;
        case 401: s.predictionReticle = on; break;
        case 500: s.skillshotAimOn = on; break;
        case 501: s.hookRememberDodgers = on; break;
        case 600: s.autoSpell = on; break;
        case 601: s.autoRetrib = on; break;
        case 602: s.retribLord = on; s.retribTurtle = on; break;
        case 603: s.retribBlueBuff = on; s.retribRedBuff = on; break;
        case 604: s.autoRetreat = on; break;
        case 605: s.autoLane = on; break;
        case 606: s.autoFarm = on; break;
        case 607: s.autoFarmHarvest = on; s.autoFarmReplant = on; break;
        case 800: s.comboEnabled = on; break;
        case 801: s.fastCombo = on; break;
        case 802: s.hardFocus = on; break;
        case 803: s.ultInCombo = on; break;
        case 804: s.ignoreInvisible = on; break;
        case 900: s.panicItems = on; break;
        case 1000: s.forceHighFps = on; break;
        case 1001: s.showFpsCounter = on; break;
        case 1003: s.streamerMode = on; break;
        case 1004:
            s.hideFromCapture = on;
            [[NSNotificationCenter defaultCenter] postNotificationName:@"PoseidonCaptureSettingChanged" object:nil];
            break;
        case 1200: s.draftDrawOnScreen = on; break;
    }
    s.SaveDefaults(s.currentHeroId);
}

- (void)droneToggled:(ZChip*)c { Poseidon::Settings::Shared().droneView = [c isOn]; Poseidon::Settings::Shared().SaveDefaults(); }
- (void)aimbotToggle:(ZChip*)c { Poseidon::Settings::Shared().aimbotOn = [c isOn]; }
- (void)aimbotPriority:(UIButton*)b {
    Poseidon::Settings& s = Poseidon::Settings::Shared();
    s.aimPriority = (Poseidon::AimTargetPriority)(((int)s.aimPriority + 1) % 5);
    [b setTitle:[NSString stringWithFormat:@"Target: %s", Poseidon::PriorityTitle(s.aimPriority)] forState:UIControlStateNormal];
}

- (void)updateLblForSlider:(UISlider*)sl prefix:(NSString*)pfx fmt:(NSString*)fmt {
    UILabel* lbl = (UILabel*)[sl.superview viewWithTag:sl.tag + 5000];
    if (lbl) lbl.text = [NSString stringWithFormat:@"%@: %@", pfx, [NSString stringWithFormat:fmt, sl.value]];
}

- (void)boxThickChanged:(UISlider*)sl {
    Poseidon::Settings::Shared().boxThickness = sl.value;
    _boxPreview.lineW = sl.value;
    [_boxPreview setNeedsDisplay];
    [self updateLblForSlider:sl prefix:@"Box thickness" fmt:@"%.1f pt"];
}
- (void)droneZoom:(UISlider*)sl { Poseidon::Settings::Shared().droneZoom = sl.value; [self updateLblForSlider:sl prefix:@"Zoom out" fmt:@"%.2fx"]; }
- (void)aimbotSpeed:(UISlider*)sl { Poseidon::Settings::Shared().aimSpeed = sl.value; [self updateLblForSlider:sl prefix:@"Aim speed" fmt:@"%.0f"]; }
- (void)aimbotDistance:(UISlider*)sl { Poseidon::Settings::Shared().aimDistance = sl.value; [self updateLblForSlider:sl prefix:@"Distance" fmt:@"%.0f"]; }
- (void)aimLeadMulChanged:(UISlider*)sl { Poseidon::Settings::Shared().aimLeadMul = sl.value; [self updateLblForSlider:sl prefix:@"Lead multiplier" fmt:@"%.2fx"]; }
- (void)hookRangeChanged:(UISlider*)sl { Poseidon::Settings::Shared().hookRange = sl.value; [self updateLblForSlider:sl prefix:@"Range" fmt:@"%.0f"]; }
- (void)hookSpeedChanged:(UISlider*)sl { Poseidon::Settings::Shared().hookSpeed = sl.value; [self updateLblForSlider:sl prefix:@"Projectile speed" fmt:@"%.0f"]; }
- (void)retribMarginChanged:(UISlider*)sl { Poseidon::Settings::Shared().retribMargin = sl.value; [self updateLblForSlider:sl prefix:@"Retribution lethal margin" fmt:@"%.2f"]; }
- (void)comboGapMulChanged:(UISlider*)sl { Poseidon::Settings::Shared().comboGapMul = sl.value; [self updateLblForSlider:sl prefix:@"Combo delay" fmt:@"%.2fx"]; }
- (void)comboSizeChanged:(UISlider*)sl { Poseidon::Settings::Shared().comboSize = sl.value; [self updateLblForSlider:sl prefix:@"Button size" fmt:@"%.0f"]; }
- (void)panicHpChanged:(UISlider*)sl { Poseidon::Settings::Shared().panicHpPct = sl.value; [self updateLblForSlider:sl prefix:@"Trigger at HP" fmt:@"%.0f%%"]; }
- (void)fnReachChanged:(UISlider*)sl { Poseidon::Settings::Shared().fnReach = sl.value; [self updateLblForSlider:sl prefix:@"Cable reach" fmt:@"%.1f"]; }

- (void)enemyColorTapped:(UIButton*)b {
    Poseidon::Settings::Shared().enemyColorIdx = (int)(b.tag - 250);
    _boxPreview.colorA = Poseidon::Settings::Shared().enemyColorIdx;
    [_boxPreview setNeedsDisplay];
}

- (void)radarFlipTapped:(UIButton*)b {
    Poseidon::Settings& s = Poseidon::Settings::Shared();
    s.radarFlip = (Poseidon::RadarFlipMode)(((int)s.radarFlip + 1) % 3);
    const char* labels[] = {"Radar side: auto", "Radar side: never flipped", "Radar side: always flipped"};
    [b setTitle:[NSString stringWithUTF8String:labels[(int)s.radarFlip]] forState:UIControlStateNormal];
}

- (void)comboArrangeToggle:(ZChip*)c { Poseidon::Settings::Shared().comboArrange = [c isOn]; }
- (void)crFabToggle:(ZChip*)c { Poseidon::Settings::Shared().crFabOn = [c isOn]; }
- (void)lagSwitchToggled:(ZChip*)c {
    if ([c isOn]) Poseidon::Features::TriggerLagSwitch(Poseidon::Settings::Shared().lagDuration);
    else Poseidon::Settings::Shared().lagSwitchOn = false;
}
- (void)fpsTargetTapped:(UIButton*)b {
    Poseidon::Settings& s = Poseidon::Settings::Shared();
    s.fpsTarget = (s.fpsTarget == 60) ? 90 : (s.fpsTarget == 90 ? 120 : 60);
    [b setTitle:[NSString stringWithFormat:@"Target: %d FPS", s.fpsTarget] forState:UIControlStateNormal];
}

- (void)heroSearchChanged:(UITextField*)tf {
    NSString* q = tf.text.lowercaseString;
    for (UIButton* hb in _heroGridButtons) {
        NSString* title = [hb titleForState:UIControlStateNormal].lowercaseString;
        hb.hidden = (q.length > 0 && ![title containsString:q]);
    }
}

- (void)heroPickTapped:(UIButton*)b {
    Poseidon::Settings& s = Poseidon::Settings::Shared();
    s.currentHeroId = (int)b.tag;
    s.LoadDefaults(s.currentHeroId);
    _heroComboLbl.text = [NSString stringWithFormat:@"%@: %s",
                          [b titleForState:UIControlStateNormal],
                          Poseidon::Features::ComboDescriptionForHero(s.currentHeroId)];
}

- (void)heroProfSaveTapped:(UIButton*)b {
    Poseidon::Settings& s = Poseidon::Settings::Shared();
    if (s.currentHeroId > 0) s.SaveDefaults(s.currentHeroId);
}

- (void)heroProfClearTapped:(UIButton*)b {
    Poseidon::Settings& s = Poseidon::Settings::Shared();
    if (s.currentHeroId > 0) s.ClearHeroProfile(s.currentHeroId);
}

- (void)terminalTapped:(UIButton*)b {
    _terminalLbl.text = [[Poseidon::AntiCheat::TerminalLogs() valueForKey:@"description"] componentsJoinedByString:@"\n"];
}

- (void)skinCatalogTapped:(UIButton*)b {
    ZSkinBrowser* browser = [ZSkinBrowser new];
    UIViewController* root = self.window.rootViewController;
    [root presentViewController:browser animated:YES completion:nil];
}

- (void)langChanged:(UIButton*)b {
    Poseidon::Settings& s = Poseidon::Settings::Shared();
    s.language = (Poseidon::MenuLanguage)(((int)s.language + 1) % 4);
    const char* langs[] = {"Language: English", "Language: Bahasa Indonesia", "Language: Türkçe", "Language: ភាសាខ្មែរ"};
    [b setTitle:[NSString stringWithUTF8String:langs[(int)s.language]] forState:UIControlStateNormal];
}

- (void)wipeAccountTapped:(UIButton*)b { Poseidon::Features::TriggerAccountWipe(); }
- (void)fnProbeWalls:(UIButton*)b {}
- (void)aboutBuildTapped:(UIButton*)b {}

- (BOOL)textFieldShouldReturn:(UITextField*)tf {
    [tf resignFirstResponder];
    return YES;
}

@end
