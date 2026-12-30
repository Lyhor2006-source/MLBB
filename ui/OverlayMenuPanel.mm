#import "OverlayMenuPanel.h"
#import "OverlayControls.h"
#import "OverlayWindow.h"
#import "PoseidonConfig.h"
#import "ZSkinBrowser.h"
#import "GameFeatures.h"
#import <QuartzCore/QuartzCore.h>
#import <sys/utsname.h>

namespace Poseidon { namespace AntiCheat { NSArray<NSString*>* TerminalLogs(); } }

static UIColor* PGold(CGFloat a) { return [UIColor colorWithRed:0.980 green:0.804 blue:0.392 alpha:a]; }
static UIColor* PObsidian(CGFloat a) { return [UIColor colorWithRed:0.031 green:0.027 blue:0.059 alpha:a]; }
static UIColor* PCardBg(void) { return [UIColor colorWithRed:0.067 green:0.059 blue:0.102 alpha:0.96]; }
static UIColor* PChipOffBg(void) { return [UIColor colorWithRed:0.086 green:0.078 blue:0.122 alpha:0.96]; }
static UIColor* PIvory(CGFloat a) { return [UIColor colorWithRed:0.984 green:0.949 blue:0.970 alpha:a]; }
static UIColor* PMuted(void) { return [UIColor colorWithRed:0.655 green:0.612 blue:0.541 alpha:0.82]; }
static UIColor* PBronze(CGFloat a) { return [UIColor colorWithRed:0.753 green:0.518 blue:0.216 alpha:a]; }

static UIImage* MenuSF(NSString* name, CGFloat pt) {
    if (@available(iOS 13.0, *)) {
        UIImageSymbolConfiguration* cfg = [UIImageSymbolConfiguration configurationWithPointSize:pt weight:UIImageSymbolWeightSemibold];
        UIImage* img = [UIImage systemImageNamed:name withConfiguration:cfg];
        return [img imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    }
    return nil;
}

static NSString* TabSFName(NSString* name) {
    if ([name isEqualToString:@"HOME"]) return @"house.fill";
    if ([name isEqualToString:@"VISION"]) return @"eye.fill";
    if ([name isEqualToString:@"AUTOMATION"]) return @"bolt.fill";
    if ([name isEqualToString:@"HEROES"]) return @"person.2.fill";
    if ([name isEqualToString:@"DRAFT"]) return @"list.bullet.rectangle.fill";
    return @"gearshape.fill";
}

@interface OverlayMenuPanel () <UITextFieldDelegate>
@end

@implementation OverlayMenuPanel {
    NSString* _pageName[6];
    UIScrollView* _rootScroll[6];
    UIView* _rootContent[6];
    float _rootH[6];

    // Drill-down subpages per tab (index 0..11, -1 = root grid visible)
    UIScrollView* _drillScroll[6][12];
    UIView* _drillContent[6][12];
    NSString* _drillTitle[6][12];
    float _drillH[6][12];
    int _drillCount[6];
    int _drillOpen[6];

    int _pageCount;
    int _curPage;

    UIView* _headerBar;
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
    NSMutableDictionary<NSNumber*, ZChip*>* _chipByTag;

    UIView* _logoBadge;
    UILabel* _headerStatus;

    // Active box builder state
    UIView* _buildTarget;
    CGFloat _buildY;
    UIView* _curBox;
    CGFloat _curBoxStartY;
    CGFloat _gridY;
    int _gridCols;
    int _gridCellIdx;

    // Hero roster + detail + section drill
    UIScrollView* _heroRoster;
    UIView* _heroRosterBox;
    CGFloat _heroGridStartY;
    UILabel* _heroNoResults;
    UIScrollView* _heroDetail;
    UIView* _heroDetailContent;
    UITextField* _heroSearch;
    UIImageView* _heroSelBadge;
    UILabel* _heroSelNameLbl;
    UILabel* _heroComboLbl;
    NSMutableArray<UIButton*>* _heroGridButtons;
    NSMutableArray<UILabel*>* _heroGridLabels;
    UIView* _heroSecMenu;
    UIView* _heroSecMenuCard;
    UIButton* _heroSecTile[14];
    UIView* _heroSecBox[14];
    NSString* _heroSecTitle[14];
    int _heroSecCount;

    ZBoxPreview* _boxPreview;
    ZBoxPreview* _hpPreview;
    ZBoxPreview* _namePreview;
    ZBoxPreview* _monBoxPreview;
    ZBoxPreview* _monHpPreview;
    UILabel* _terminalLbl;
    NSArray<UIButton*>* _swatchRows[5];
}

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        _pageCount = 0;
        _curPage = 0;
        for (int i = 0; i < 6; ++i) {
            _drillCount[i] = 0;
            _drillOpen[i] = -1;
        }
        _tabButtons = [NSMutableArray array];
        _heroGridButtons = [NSMutableArray array];
        _heroGridLabels = [NSMutableArray array];
        _chipByTag = [NSMutableDictionary dictionary];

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

        // Header bar isolates drag gesture from sliders, scroll views, and chips
        _headerBar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, frame.size.width, 54.0)];
        _headerBar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        _headerBar.backgroundColor = [UIColor clearColor];
        [_backTint addSubview:_headerBar];

        CAGradientLayer* hdrWash = [CAGradientLayer layer];
        hdrWash.frame = _headerBar.bounds;
        hdrWash.colors = @[
            (__bridge id)PGold(0.20).CGColor,
            (__bridge id)PBronze(0.08).CGColor,
            (__bridge id)PGold(0.0).CGColor
        ];
        hdrWash.locations = @[@0.0, @0.45, @1.0];
        hdrWash.startPoint = CGPointMake(0.0, 0.5);
        hdrWash.endPoint = CGPointMake(1.0, 0.5);
        [_headerBar.layer addSublayer:hdrWash];

        CAGradientLayer* hdrLine = [CAGradientLayer layer];
        hdrLine.frame = CGRectMake(0, 52.5, frame.size.width, 1.5);
        hdrLine.colors = @[
            (__bridge id)PGold(0.0).CGColor,
            (__bridge id)PGold(0.85).CGColor,
            (__bridge id)PGold(0.0).CGColor
        ];
        hdrLine.startPoint = CGPointMake(0.0, 0.5);
        hdrLine.endPoint = CGPointMake(1.0, 0.5);
        [_headerBar.layer addSublayer:hdrLine];

        [self buildHeader:_headerBar.bounds];

        UIPanGestureRecognizer* drag = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(dragMenu:)];
        [_headerBar addGestureRecognizer:drag];

        // Sidebar: x=0..128, y=54..H
        _tabSidebar = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 54.0, 128.0, frame.size.height - 54.0)];
        _tabSidebar.autoresizingMask = UIViewAutoresizingFlexibleHeight;
        _tabSidebar.showsVerticalScrollIndicator = NO;
        _tabSidebar.alwaysBounceVertical = YES;
        [_backTint addSubview:_tabSidebar];

        UIView* sideSep = [[UIView alloc] initWithFrame:CGRectMake(129.0, 54.0, 1.0, frame.size.height - 54.0)];
        sideSep.autoresizingMask = UIViewAutoresizingFlexibleHeight;
        sideSep.backgroundColor = PGold(0.18);
        [_backTint addSubview:sideSep];

        _tabHighlight = [[UIView alloc] initWithFrame:CGRectMake(8.0, 24.0, 112.0, 30.0)];
        _tabHighlight.backgroundColor = PGold(0.18);
        _tabHighlight.layer.cornerRadius = 7.0;
        _tabHighlight.layer.borderWidth = 1.0;
        _tabHighlight.layer.borderColor = PGold(0.68).CGColor;
        _tabHighlight.userInteractionEnabled = NO;
        [_tabSidebar addSubview:_tabHighlight];

        _tabIndicator = [[UIView alloc] initWithFrame:CGRectMake(7.0, 29.0, 3.0, 20.0)];
        _tabIndicator.backgroundColor = PGold(1.0);
        _tabIndicator.layer.cornerRadius = 1.5;
        _tabIndicator.userInteractionEnabled = NO;
        [_tabSidebar addSubview:_tabIndicator];

        // Content container: x=132, y=54
        _card = [[UIView alloc] initWithFrame:CGRectMake(132.0, 54.0, frame.size.width - 132.0, frame.size.height - 54.0)];
        _card.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _card.backgroundColor = [UIColor clearColor];
        _card.clipsToBounds = YES;
        [_backTint addSubview:_card];

        [self buildAllPages];
        [self layoutSidebarTabs];
        [self showPage:0];
    }
    return self;
}

- (void)buildHeader:(CGRect)rect {
    _logoBadge = [[UIView alloc] initWithFrame:CGRectMake(16.0, 11.0, 32.0, 32.0)];
    _logoBadge.layer.cornerRadius = 9.0;
    _logoBadge.clipsToBounds = YES;
    _logoBadge.backgroundColor = PObsidian(1.0);
    _logoBadge.layer.borderWidth = 1.0;
    _logoBadge.layer.borderColor = PBronze(0.9).CGColor;
    [_headerBar addSubview:_logoBadge];

    UIGraphicsImageRendererFormat* rFmt = [UIGraphicsImageRendererFormat preferredFormat];
    rFmt.opaque = NO;
    UIGraphicsImageRenderer* r = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(32.0, 32.0) format:rFmt];
    UIImage* badgeImg = [r imageWithActions:^(UIGraphicsImageRendererContext* ctx) {
        UIBezierPath* crest = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(2.0, 2.0, 28.0, 28.0) cornerRadius:7.0];
        [PGold(0.14) setFill];
        [crest fill];
        // Geometric Zetta-style sharp vector mark (trident/Z crest)
        UIBezierPath* z = [UIBezierPath bezierPath];
        [z moveToPoint:CGPointMake(9.5, 9.0)];
        [z addLineToPoint:CGPointMake(22.5, 9.0)];
        [z addLineToPoint:CGPointMake(10.0, 23.0)];
        [z addLineToPoint:CGPointMake(22.5, 23.0)];
        [z moveToPoint:CGPointMake(16.0, 6.5)];
        [z addLineToPoint:CGPointMake(16.0, 25.5)];
        [PGold(1.0) setStroke];
        z.lineWidth = 2.2;
        z.lineCapStyle = kCGLineCapRound;
        z.lineJoinStyle = kCGLineJoinRound;
        [z stroke];
    }];
    UIImageView* emblem = [[UIImageView alloc] initWithImage:badgeImg];
    emblem.frame = _logoBadge.bounds;
    emblem.contentMode = UIViewContentModeScaleAspectFit;
    [_logoBadge addSubview:emblem];

    UILabel* brand = [[UILabel alloc] initWithFrame:CGRectMake(58.0, 10.0, 180.0, 18.0)];
    brand.text = @"0xPOSEIDON";
    brand.font = [UIFont systemFontOfSize:14.0 weight:UIFontWeightHeavy];
    brand.textColor = PIvory(1.0);
    [_headerBar addSubview:brand];

    _menuLocation = [[UILabel alloc] initWithFrame:CGRectMake(58.0, 29.0, 240.0, 14.0)];
    _menuLocation.text = @"HOME";
    _menuLocation.font = [UIFont systemFontOfSize:10.0 weight:UIFontWeightMedium];
    _menuLocation.textColor = PMuted();
    [_headerBar addSubview:_menuLocation];

    _headerStatus = [[UILabel alloc] initWithFrame:CGRectMake(rect.size.width - 224.0, 18.0, 166.0, 18.0)];
    _headerStatus.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    _headerStatus.text = @"FULL  ·  0xposeidon v1.0";
    _headerStatus.textAlignment = NSTextAlignmentRight;
    _headerStatus.font = [UIFont systemFontOfSize:10.0 weight:UIFontWeightSemibold];
    _headerStatus.textColor = PGold(0.92);
    [_headerBar addSubview:_headerStatus];

    UIButton* closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    closeBtn.frame = CGRectMake(rect.size.width - 46.0, 12.0, 30.0, 30.0);
    closeBtn.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    closeBtn.backgroundColor = PGold(0.10);
    closeBtn.layer.cornerRadius = 15.0;
    closeBtn.layer.borderWidth = 1.0;
    closeBtn.layer.borderColor = PGold(0.38).CGColor;
    closeBtn.tintColor = PGold(1.0);
    UIImage* xm = MenuSF(@"xmark", 13.0);
    if (xm) {
        [closeBtn setImage:xm forState:UIControlStateNormal];
    } else {
        [closeBtn setTitle:@"X" forState:UIControlStateNormal];
    }
    [closeBtn addTarget:self action:@selector(closeMenu) forControlEvents:UIControlEventTouchUpInside];
    [_headerBar addSubview:closeBtn];
}

// --- Scrollable Root + Drill Page Builders ---
- (int)startPageNamed:(const char*)name title:(NSString*)title subtitle:(NSString*)sub {
    int idx = _pageCount++;
    _pageName[idx] = [NSString stringWithUTF8String:name];

    UIScrollView* sv = [[UIScrollView alloc] initWithFrame:_card.bounds];
    sv.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    sv.showsVerticalScrollIndicator = YES;
    sv.alwaysBounceVertical = YES;
    sv.hidden = YES;
    [_card addSubview:sv];

    UIView* content = [[UIView alloc] initWithFrame:CGRectMake(0, 0, _card.bounds.size.width, 400)];
    content.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [sv addSubview:content];

    _rootScroll[idx] = sv;
    _rootContent[idx] = content;
    _buildTarget = content;
    _buildY = 10.0;
    [self addPageHero:title subtitle:sub];
    _rootH[idx] = (float)_buildY;
    return idx;
}

- (void)finishRootPage:(int)idx {
    CGFloat h = MAX(_buildY + 14.0, _rootScroll[idx].bounds.size.height);
    _rootContent[idx].frame = CGRectMake(0, 0, _card.bounds.size.width, h);
    _rootScroll[idx].contentSize = CGSizeMake(_card.bounds.size.width, h);
    _rootH[idx] = (float)h;
}

- (int)beginDrillForPage:(int)pageIdx title:(NSString*)title header:(NSString*)hdr {
    int d = _drillCount[pageIdx]++;
    _drillTitle[pageIdx][d] = title;

    UIScrollView* sv = [[UIScrollView alloc] initWithFrame:_card.bounds];
    sv.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    sv.showsVerticalScrollIndicator = YES;
    sv.alwaysBounceVertical = YES;
    sv.hidden = YES;
    [_card addSubview:sv];

    UIView* content = [[UIView alloc] initWithFrame:CGRectMake(0, 0, _card.bounds.size.width, 400)];
    content.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [sv addSubview:content];

    _drillScroll[pageIdx][d] = sv;
    _drillContent[pageIdx][d] = content;
    _buildTarget = content;
    _buildY = 10.0;

    [self addDrillBackButtonForPage:pageIdx];
    [self addSectionHeader:hdr];
    return d;
}

- (void)finishDrillForPage:(int)pageIdx index:(int)d {
    CGFloat h = MAX(_buildY + 14.0, _drillScroll[pageIdx][d].bounds.size.height);
    _drillContent[pageIdx][d].frame = CGRectMake(0, 0, _card.bounds.size.width, h);
    _drillScroll[pageIdx][d].contentSize = CGSizeMake(_card.bounds.size.width, h);
    _drillH[pageIdx][d] = (float)h;
}

- (void)addDrillBackButtonForPage:(int)pageIdx {
    UIButton* back = [UIButton buttonWithType:UIButtonTypeSystem];
    back.frame = CGRectMake(12.0, _buildY, 86.0, 28.0);
    back.tag = pageIdx;
    back.backgroundColor = PGold(0.14);
    back.layer.cornerRadius = 8.0;
    back.layer.borderWidth = 1.0;
    back.layer.borderColor = PGold(0.45).CGColor;
    back.tintColor = PGold(1.0);
    back.titleLabel.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightBold];
    UIImage* chev = MenuSF(@"chevron.left", 11.0);
    if (chev) {
        [back setImage:chev forState:UIControlStateNormal];
        [back setTitle:@" Back" forState:UIControlStateNormal];
    } else {
        [back setTitle:@"< Back" forState:UIControlStateNormal];
    }
    [back addTarget:self action:@selector(drillBackTapped:) forControlEvents:UIControlEventTouchUpInside];
    [_buildTarget addSubview:back];
    _buildY += 36.0;
}

- (void)addPageHero:(NSString*)title subtitle:(NSString*)sub {
    CGFloat w = _card.bounds.size.width;
    UILabel* t = [[UILabel alloc] initWithFrame:CGRectMake(14.0, _buildY, w - 28.0, 21.0)];
    t.text = title;
    t.font = [UIFont boldSystemFontOfSize:16.0];
    t.textColor = PIvory(1.0);
    [_buildTarget addSubview:t];

    UILabel* s = [[UILabel alloc] initWithFrame:CGRectMake(14.0, _buildY + 20.0, w - 28.0, 15.0)];
    s.text = sub;
    s.font = [UIFont systemFontOfSize:10.5 weight:UIFontWeightMedium];
    s.textColor = PMuted();
    [_buildTarget addSubview:s];
    _buildY += 42.0;
}

- (void)addSectionHeader:(NSString*)hdr {
    CGFloat w = _card.bounds.size.width;
    UILabel* l = [[UILabel alloc] initWithFrame:CGRectMake(14.0, _buildY + 2.0, w - 28.0, 15.0)];
    l.text = hdr.uppercaseString;
    l.font = [UIFont systemFontOfSize:9.5 weight:UIFontWeightBold];
    l.textColor = PGold(0.90);
    [_buildTarget addSubview:l];
    _buildY += 21.0;
}

- (void)cardBeginCols:(int)cols {
    CGFloat w = _card.bounds.size.width;
    _curBoxStartY = _buildY;
    _gridCols = MAX(1, cols);
    _gridCellIdx = 0;
    _curBox = [[UIView alloc] initWithFrame:CGRectMake(12.0, _buildY, w - 24.0, 40.0)];
    _curBox.backgroundColor = PCardBg();
    _curBox.layer.cornerRadius = 12.0;
    _curBox.layer.borderWidth = 1.0;
    _curBox.layer.borderColor = PGold(0.24).CGColor;
    _curBox.clipsToBounds = YES;
    [_buildTarget addSubview:_curBox];
    _gridY = 10.0;
}

- (void)cardEnd {
    if (!_curBox) return;
    if (_gridCellIdx % _gridCols != 0) _gridY += 40.0;
    CGFloat totalH = MAX(32.0, _gridY + 6.0);
    CGRect f = _curBox.frame;
    f.size.height = totalH;
    _curBox.frame = f;
    _buildY = _curBoxStartY + totalH + 10.0;
    _curBox = nil;
}

- (void)cardFlushRow {
    if (_gridCellIdx % _gridCols != 0) {
        _gridY += 40.0;
        _gridCellIdx = 0;
    }
}

- (void)cardAddDrillTile:(NSString*)title icon:(NSString*)sfName page:(int)pageIdx index:(int)subIdx {
    if (!_curBox) return;
    CGFloat innerW = _curBox.bounds.size.width - 20.0;
    CGFloat gap = 8.0;
    CGFloat cellW = (_gridCols == 2) ? (innerW - gap) * 0.5 : innerW;
    int col = _gridCellIdx % _gridCols;
    CGFloat cx = 10.0 + col * (cellW + gap);

    UIButton* btn = [UIButton buttonWithType:UIButtonTypeCustom];
    btn.frame = CGRectMake(cx, _gridY, cellW, 36.0);
    btn.tag = pageIdx * 100 + subIdx;
    btn.backgroundColor = PChipOffBg();
    btn.layer.cornerRadius = 9.0;
    btn.layer.borderWidth = 1.0;
    btn.layer.borderColor = PGold(0.24).CGColor;

    UIImageView* iv = [[UIImageView alloc] initWithFrame:CGRectMake(10.0, 10.0, 16.0, 16.0)];
    iv.contentMode = UIViewContentModeScaleAspectFit;
    iv.tintColor = PGold(0.95);
    iv.image = MenuSF(sfName, 12.0);
    iv.userInteractionEnabled = NO;
    [btn addSubview:iv];

    UILabel* lbl = [[UILabel alloc] initWithFrame:CGRectMake(32.0, 0.0, cellW - 54.0, 36.0)];
    lbl.text = title;
    lbl.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightSemibold];
    lbl.textColor = PIvory(0.95);
    lbl.lineBreakMode = NSLineBreakByTruncatingTail;
    [btn addSubview:lbl];

    UIImageView* chev = [[UIImageView alloc] initWithFrame:CGRectMake(cellW - 22.0, 11.0, 14.0, 14.0)];
    chev.contentMode = UIViewContentModeScaleAspectFit;
    chev.tintColor = PGold(0.75);
    chev.image = MenuSF(@"chevron.right", 11.0);
    chev.userInteractionEnabled = NO;
    [btn addSubview:chev];

    [btn addTarget:self action:@selector(drillTileTapped:) forControlEvents:UIControlEventTouchUpInside];
    [_curBox addSubview:btn];

    ++_gridCellIdx;
    if (_gridCellIdx % _gridCols == 0) _gridY += 42.0;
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
    if (tag > 0) _chipByTag[@(tag)] = chip;

    ++_gridCellIdx;
    if (_gridCellIdx % _gridCols == 0) _gridY += 40.0;
}

- (void)cardAddToggleSub:(NSString*)title sub:(NSString*)sub icon:(NSString*)icon on:(BOOL)on tag:(NSInteger)tag action:(SEL)sel {
    if (!_curBox) return;
    [self cardFlushRow];
    CGFloat innerW = _curBox.bounds.size.width - 20.0;

    ZChip* chip = [[ZChip alloc] initWithFrame:CGRectMake(10.0, _gridY, innerW, 34.0)];
    chip.tag = tag;
    [chip setTitle:title];
    if (icon.length) [chip setIconKind:icon];
    [chip setTint:PGold(1.0)];
    [chip setOn:on animated:NO];
    [chip addTarget:self action:sel forControlEvents:UIControlEventValueChanged];
    [_curBox addSubview:chip];
    if (tag > 0) _chipByTag[@(tag)] = chip;
    _gridY += 36.0;

    if (sub.length) {
        UILabel* sl = [[UILabel alloc] initWithFrame:CGRectMake(14.0, _gridY, innerW - 8.0, 14.0)];
        sl.text = sub;
        sl.font = [UIFont systemFontOfSize:10.0 weight:UIFontWeightRegular];
        sl.textColor = PMuted();
        [_curBox addSubview:sl];
        _gridY += 18.0;
    } else {
        _gridY += 4.0;
    }
}

- (void)cardAddInfoRow:(NSString*)key value:(NSString*)val {
    if (!_curBox) return;
    [self cardFlushRow];
    CGFloat innerW = _curBox.bounds.size.width - 20.0;
    UILabel* kl = [[UILabel alloc] initWithFrame:CGRectMake(12.0, _gridY, innerW * 0.45, 22.0)];
    kl.text = key;
    kl.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightMedium];
    kl.textColor = PMuted();
    [_curBox addSubview:kl];

    UILabel* vl = [[UILabel alloc] initWithFrame:CGRectMake(12.0 + innerW * 0.45, _gridY, innerW * 0.55 - 4.0, 22.0)];
    vl.text = val;
    vl.textAlignment = NSTextAlignmentRight;
    vl.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightBold];
    vl.textColor = PGold(1.0);
    [_curBox addSubview:vl];
    _gridY += 26.0;
}

- (void)cardAddNote:(NSString*)note {
    if (!_curBox) return;
    [self cardFlushRow];
    CGFloat innerW = _curBox.bounds.size.width - 24.0;
    CGSize sz = [note boundingRectWithSize:CGSizeMake(innerW, 400.0)
                                   options:NSStringDrawingUsesLineFragmentOrigin
                                attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:10.5]}
                                   context:nil].size;
    CGFloat h = ceil(sz.height) + 4.0;
    UILabel* nl = [[UILabel alloc] initWithFrame:CGRectMake(12.0, _gridY, innerW, h)];
    nl.text = note;
    nl.numberOfLines = 0;
    nl.font = [UIFont systemFontOfSize:10.5 weight:UIFontWeightRegular];
    nl.textColor = PMuted();
    [_curBox addSubview:nl];
    _gridY += h + 8.0;
}

- (void)cardAddSlider:(NSString*)title value:(float)val min:(float)mn max:(float)mx fmt:(NSString*)fmt tag:(NSInteger)tag action:(SEL)sel {
    if (!_curBox) return;
    [self cardFlushRow];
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

- (void)cardAddButton:(NSString*)title icon:(NSString*)sfName filled:(BOOL)filled tag:(NSInteger)tag action:(SEL)sel {
    if (!_curBox) return;
    [self cardFlushRow];
    CGFloat innerW = _curBox.bounds.size.width - 20.0;

    UIButton* btn = [UIButton buttonWithType:UIButtonTypeSystem];
    btn.frame = CGRectMake(10.0, _gridY, innerW, 34.0);
    btn.tag = tag;
    btn.layer.cornerRadius = 8.0;
    btn.clipsToBounds = YES;
    btn.titleLabel.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightSemibold];
    [btn setTitle:title forState:UIControlStateNormal];

    if (filled) {
        btn.backgroundColor = PGold(0.20);
        btn.layer.borderWidth = 1.4;
        btn.layer.borderColor = PGold(0.85).CGColor;
        [btn setTitleColor:PIvory(1.0) forState:UIControlStateNormal];
        btn.tintColor = PGold(1.0);
    } else {
        btn.backgroundColor = PChipOffBg();
        btn.layer.borderWidth = 1.0;
        btn.layer.borderColor = PGold(0.24).CGColor;
        [btn setTitleColor:PIvory(0.92) forState:UIControlStateNormal];
        btn.tintColor = PMuted();
    }

    if (sfName.length) {
        UIImageView* iv = [[UIImageView alloc] initWithFrame:CGRectMake(10.0, 10.0, 14.0, 14.0)];
        iv.contentMode = UIViewContentModeScaleAspectFit;
        iv.image = MenuSF(sfName, 11.0);
        iv.tintColor = filled ? PGold(1.0) : PMuted();
        iv.userInteractionEnabled = NO;
        [btn addSubview:iv];
    }

    [btn addTarget:self action:sel forControlEvents:UIControlEventTouchUpInside];
    [_curBox addSubview:btn];
    _gridY += 40.0;
}

- (void)cardAddSwatches:(NSString*)label selected:(int)selected slot:(int)slot tagBase:(NSInteger)tagBase action:(SEL)sel {
    if (!_curBox) return;
    [self cardFlushRow];
    if (label.length) {
        UILabel* l = [[UILabel alloc] initWithFrame:CGRectMake(10.0, _gridY, 160.0, 14.0)];
        l.text = label;
        l.font = [UIFont systemFontOfSize:10.5 weight:UIFontWeightSemibold];
        l.textColor = PMuted();
        [_curBox addSubview:l];
        _gridY += 16.0;
    }
    NSArray<UIColor*>* pal = Poseidon::Settings::SwatchPalette();
    NSMutableArray<UIButton*>* btns = [NSMutableArray array];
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
        [btns addObject:b];
    }
    if (slot >= 0 && slot < 5) _swatchRows[slot] = btns;
    _gridY += 30.0;
}

- (void)cardAddSegmented:(NSArray<NSString*>*)items selected:(int)sel tag:(NSInteger)tag action:(SEL)action {
    if (!_curBox) return;
    [self cardFlushRow];
    CGFloat innerW = _curBox.bounds.size.width - 20.0;
    UISegmentedControl* seg = [[UISegmentedControl alloc] initWithItems:items];
    seg.frame = CGRectMake(10.0, _gridY, innerW, 28.0);
    seg.tag = tag;
    if (sel >= 0 && sel < (int)items.count) seg.selectedSegmentIndex = sel;
    seg.backgroundColor = PChipOffBg();
    seg.tintColor = PGold(1.0);
    if (@available(iOS 13.0, *)) {
        seg.selectedSegmentTintColor = PGold(0.32);
    }
    CGFloat pt = (items.count >= 6) ? 9.5 : 11.0;
    [seg setTitleTextAttributes:@{
        NSForegroundColorAttributeName: PMuted(),
        NSFontAttributeName: [UIFont systemFontOfSize:pt weight:UIFontWeightSemibold]
    } forState:UIControlStateNormal];
    [seg setTitleTextAttributes:@{
        NSForegroundColorAttributeName: PIvory(1.0),
        NSFontAttributeName: [UIFont systemFontOfSize:pt weight:UIFontWeightBold]
    } forState:UIControlStateSelected];
    seg.layer.cornerRadius = 9.0;
    seg.clipsToBounds = YES;
    [seg addTarget:self action:action forControlEvents:UIControlEventValueChanged];
    [_curBox addSubview:seg];
    _gridY += 34.0;
}

- (ZBoxPreview*)cardAddPreviewMode:(int)mode style:(int)style colorA:(int)colA colorB:(int)colB lineW:(float)lw {
    if (!_curBox) return nil;
    [self cardFlushRow];
    CGFloat innerW = _curBox.bounds.size.width - 20.0;
    ZBoxPreview* pv = [[ZBoxPreview alloc] initWithFrame:CGRectMake(10.0, _gridY, innerW, 56.0)];
    pv.previewMode = mode;
    pv.style = style;
    pv.colorA = colA;
    pv.colorB = colB;
    pv.lineW = lw;
    [_curBox addSubview:pv];
    _gridY += 62.0;
    return pv;
}

// =========================================================================
// Build exact Zetta 6-Tab Tree + Drill-Down Subpages
// =========================================================================
- (void)buildAllPages {
    Poseidon::Settings& s = Poseidon::Settings::Shared();
    CGFloat w = _card.bounds.size.width;

    // ---------------------------------------------------------------------
    // PAGE 0: HOME (jumps to SYSTEM drill pages, plus status + terminal log)
    // ---------------------------------------------------------------------
    int pHome = [self startPageNamed:"HOME" title:@"Quick access" subtitle:@"Menu and device settings"];
    [self cardBeginCols:2];
    [self cardAddDrillTile:@"Menu language" icon:@"globe" page:5 index:0];
    [self cardAddDrillTile:@"About this mod" icon:@"info.circle" page:5 index:2];
    [self cardAddDrillTile:@"My phone" icon:@"iphone" page:5 index:4];
    [self cardAddDrillTile:@"Frame rate" icon:@"gauge.with.needle.fill" page:5 index:5];
    [self cardEnd];

    [self addSectionHeader:@"status"];
    [self cardBeginCols:1];
    [self cardAddInfoRow:@"Edition" value:@"FULL"];
    [self cardAddInfoRow:@"License" value:@"ACTIVE"];
    [self cardAddButton:@"TERMINAL  -  bypass log" icon:@"shield.lefthalf.filled" filled:YES tag:103 action:@selector(terminalTapped:)];
    [self cardAddButton:@"Close menu" icon:@"xmark" filled:NO tag:104 action:@selector(closeMenu)];
    [self cardEnd];

    [self cardBeginCols:1];
    _terminalLbl = [[UILabel alloc] initWithFrame:CGRectMake(10.0, _gridY, w - 44.0, 96.0)];
    _terminalLbl.numberOfLines = 0;
    _terminalLbl.font = [UIFont monospacedSystemFontOfSize:9.5 weight:UIFontWeightRegular];
    _terminalLbl.textColor = PGold(0.92);
    _terminalLbl.text = [[Poseidon::AntiCheat::TerminalLogs() valueForKey:@"description"] componentsJoinedByString:@"\n"];
    [_curBox addSubview:_terminalLbl];
    _gridY += 100.0;
    [self cardEnd];
    [self finishRootPage:pHome];

    // ---------------------------------------------------------------------
    // PAGE 1: VISION (6 top category tiles + 4 Appearance tiles -> drill subpages)
    // ---------------------------------------------------------------------
    int pVis = [self startPageNamed:"VISION" title:@"Vision" subtitle:@"what you see in the match"];
    [self cardBeginCols:2];
    [self cardAddDrillTile:@"Boxes and bars" icon:@"eye.fill" page:pVis index:0];
    [self cardAddDrillTile:@"Cooldowns" icon:@"clock.fill" page:pVis index:1];
    [self cardAddDrillTile:@"Aim help" icon:@"scope" page:pVis index:2];
    [self cardAddDrillTile:@"Radar" icon:@"dot.radiowaves.left.and.right" page:pVis index:3];
    [self cardAddDrillTile:@"Jungle and Lord" icon:@"flame.fill" page:pVis index:4];
    [self cardAddDrillTile:@"Danger warnings" icon:@"exclamationmark.triangle.fill" page:pVis index:5];
    [self cardEnd];

    [self addSectionHeader:@"Appearance"];
    [self cardBeginCols:2];
    [self cardAddDrillTile:@"ESP style" icon:@"slider.horizontal.3" page:pVis index:6];
    [self cardAddDrillTile:@"Text & colour" icon:@"textformat" page:pVis index:7];
    [self cardAddDrillTile:@"Monster style" icon:@"paintbrush.fill" page:pVis index:8];
    [self cardAddDrillTile:@"Dot colours" icon:@"circle.hexagongrid.fill" page:pVis index:9];
    [self cardEnd];
    [self finishRootPage:pVis];

    // VISION Drill 0: Boxes and bars
    int d = [self beginDrillForPage:pVis title:@"Boxes and bars" header:@"esp features"];
    [self cardBeginCols:2];
    [self cardAddChip:@"ESP Master" icon:@"eye" on:s.espMaster tag:100 action:@selector(switchChanged:)];
    [self cardAddChip:@"Enemy boxes" icon:@"eye" on:s.enemyBoxes tag:200 action:@selector(switchChanged:)];
    [self cardAddChip:@"Hero names" icon:@"hero" on:s.heroNames tag:201 action:@selector(switchChanged:)];
    [self cardAddChip:@"HP bars" icon:@"auto" on:s.hpBars tag:202 action:@selector(switchChanged:)];
    [self cardAddChip:@"Distance" icon:@"target" on:s.distanceText tag:203 action:@selector(switchChanged:)];
    [self cardAddChip:@"ESP lines" icon:@"eye" on:s.espLines tag:204 action:@selector(switchChanged:)];
    [self cardAddChip:@"Wall rays 6m" icon:@"eye" on:s.wallRays6m tag:205 action:@selector(switchChanged:)];
    [self cardAddChip:@"Wall map (full)" icon:@"eye" on:s.wallMapFull tag:206 action:@selector(switchChanged:)];
    [self cardAddChip:@"Nana passive" icon:@"hero" on:s.nanaPassive tag:207 action:@selector(switchChanged:)];
    [self cardAddToggleSub:@"Attackable only" sub:@"ignored while hidden monsters are shown" icon:@"target" on:s.attackableOnly tag:209 action:@selector(switchChanged:)];
    [self cardAddToggleSub:@"Teammate boxes" sub:@"draw boxes over your own team" icon:@"hero" on:s.teammateBoxes tag:208 action:@selector(switchChanged:)];
    [self cardAddNote:@"ESP Line turns GREEN when the enemy is visible in sight and RED when hidden in fog or a bush."];
    [self cardEnd];
    [self finishDrillForPage:pVis index:d];

    // VISION Drill 1: Cooldowns
    d = [self beginDrillForPage:pVis title:@"Cooldowns" header:@"Skill cooldowns"];
    [self cardBeginCols:1];
    [self cardAddChip:@"Skill cooldowns" icon:@"auto" on:s.skillCooldowns tag:102 action:@selector(switchChanged:)];
    [self cardAddChip:@"Countdown numbers" icon:@"settings" on:s.cdCountdownNumbers tag:210 action:@selector(switchChanged:)];
    [self cardAddSegmented:@[@"Icon + ring timer", @"Cooldown text"]
                  selected:(int)s.cdMode tag:211 action:@selector(cdModeChanged:)];
    [self cardAddSlider:@"Cooldown row size" value:s.cdRowSize min:12.0f max:28.0f fmt:@"%.1f pt" tag:212 action:@selector(cdListSizeChanged:)];
    [self cardAddNote:@"Icon + ring timer: enemy skills inside circular rings (RED cooling, GREEN ready). Cooldown text: compact text rows."];
    [self cardEnd];
    [self finishDrillForPage:pVis index:d];

    // VISION Drill 2: Aim help (Prediction & Drone)
    d = [self beginDrillForPage:pVis title:@"Aim help" header:@"prediction and drone"];
    [self cardBeginCols:1];
    [self cardAddToggleSub:@"Aimbot" sub:@"assist crosshair toward selected enemy" icon:@"target" on:s.aimbotOn tag:400 action:@selector(aimbotToggle:)];
    [self cardAddButton:[NSString stringWithFormat:@"Target: %s", Poseidon::PriorityTitle(s.aimPriority)]
                   icon:@"scope" filled:YES tag:402 action:@selector(aimbotPriority:)];
    [self cardAddSlider:@"Aim speed" value:s.aimSpeed min:2.0f max:30.0f fmt:@"%.0f" tag:410 action:@selector(aimbotSpeed:)];
    [self cardAddSlider:@"Distance" value:s.aimDistance min:5.0f max:30.0f fmt:@"%.0f" tag:411 action:@selector(aimbotDistance:)];
    [self cardAddSlider:@"Lead multiplier" value:s.aimLeadMul min:0.2f max:2.0f fmt:@"%.2fx" tag:412 action:@selector(aimLeadMulChanged:)];
    [self cardAddToggleSub:@"Prediction reticle" sub:@"where to aim a skillshot on a moving enemy" icon:@"target" on:s.predictionReticle tag:401 action:@selector(switchChanged:)];
    [self cardAddToggleSub:@"Drone view" sub:@"pull the camera back to see more map" icon:@"speed" on:s.droneView tag:101 action:@selector(droneToggled:)];
    [self cardAddSlider:@"Zoom out" value:s.droneZoom min:1.0f max:2.2f fmt:@"%.2fx" tag:221 action:@selector(droneZoom:)];
    [self cardEnd];
    [self finishDrillForPage:pVis index:d];

    // VISION Drill 3: Radar
    d = [self beginDrillForPage:pVis title:@"Radar" header:@"radar"];
    [self cardBeginCols:1];
    [self cardAddChip:@"Radar" icon:@"target" on:s.radarOn tag:300 action:@selector(switchChanged:)];
    [self cardAddToggleSub:@"Show teammates" sub:@"your own team on the radar too" icon:@"hero" on:s.radarTeammates tag:301 action:@selector(switchChanged:)];
    [self cardAddToggleSub:@"Lane minions" sub:@"small red dots, enemy waves" icon:@"target" on:s.radarLaneMinions tag:302 action:@selector(switchChanged:)];
    [self cardAddToggleSub:@"Radar frame" sub:@"white square and crosshair" icon:@"settings" on:s.radarFrame tag:307 action:@selector(switchChanged:)];
    [self cardAddSlider:@"Portrait size" value:s.heroIconSize min:60.0f max:140.0f fmt:@"%.0f%%" tag:308 action:@selector(heroIconSizeChanged:)];
    [self cardAddButton:@"Radar side: auto" icon:@"arrow.clockwise" filled:NO tag:310 action:@selector(radarFlipTapped:)];
    [self cardEnd];
    [self finishDrillForPage:pVis index:d];

    // VISION Drill 4: Jungle and Lord
    d = [self beginDrillForPage:pVis title:@"Jungle and Lord" header:@"monsters & damage"];
    [self cardBeginCols:2];
    [self cardAddChip:@"Monsters" icon:@"eye" on:s.monstersShow tag:320 action:@selector(switchChanged:)];
    [self cardAddChip:@"Monster HP" icon:@"auto" on:s.monsterHp tag:321 action:@selector(switchChanged:)];
    [self cardAddToggleSub:@"Lord and Turtle" sub:@"the objective monsters" icon:@"eye" on:s.lordTurtle tag:303 action:@selector(switchChanged:)];
    [self cardAddToggleSub:@"Jungle camps" sub:@"buff camps as well as the objectives" icon:@"eye" on:s.jungleCamps tag:304 action:@selector(switchChanged:)];
    [self cardAddToggleSub:@"Through fog" sub:@"monsters the game is not drawing" icon:@"eye" on:s.monstersThroughFog tag:305 action:@selector(switchChanged:)];
    [self cardAddToggleSub:@"Lord under attack" sub:@"blinking warning plus its HP percentage" icon:@"shield" on:s.lordAttackWarn tag:322 action:@selector(switchChanged:)];
    [self cardAddToggleSub:@"Turtle alert" sub:@"same warning for the Turtle" icon:@"shield" on:s.turtleAlert tag:323 action:@selector(switchChanged:)];
    [self cardAddToggleSub:@"Camp respawn timer" sub:@"mm:ss over a killed buff, turtle or lord" icon:@"speed" on:s.campRespawnTimer tag:306 action:@selector(switchChanged:)];
    [self cardEnd];
    [self finishDrillForPage:pVis index:d];

    // VISION Drill 5: Danger warnings
    d = [self beginDrillForPage:pVis title:@"Danger warnings" header:@"damage and warnings"];
    [self cardBeginCols:1];
    [self cardAddToggleSub:@"Combo kill check" sub:@"KILL, or how close as a percentage" icon:@"auto" on:s.comboKillCheck tag:330 action:@selector(switchChanged:)];
    [self cardAddToggleSub:@"One-hit kill" sub:@"shows 1 HIT when a single skill is enough" icon:@"auto" on:s.oneHitKill tag:331 action:@selector(switchChanged:)];
    [self cardAddToggleSub:@"Danger icon" sub:@"a nearby enemy whose single hit would kill you now" icon:@"shield" on:s.dangerIcon tag:332 action:@selector(switchChanged:)];
    [self cardAddToggleSub:@"Gank warning" sub:@"names an enemy rotating at you, about 4s out" icon:@"eye" on:s.gankWarning tag:333 action:@selector(switchChanged:)];
    [self cardEnd];
    [self finishDrillForPage:pVis index:d];

    // VISION Drill 6: ESP style (8 Box styles + 7 HP styles + live previews + sliders)
    d = [self beginDrillForPage:pVis title:@"ESP style" header:@"esp style"];
    [self cardBeginCols:1];
    [self cardAddSegmented:@[@"Outline", @"Corners", @"Rounded", @"Filled", @"3D", @"Double", @"Dashed", @"Diamond"]
                  selected:s.enemyBoxStyle tag:224 action:@selector(boxStyleChanged:)];
    _boxPreview = [self cardAddPreviewMode:0 style:s.enemyBoxStyle colorA:s.enemyColorIdx colorB:s.allyColorIdx lineW:s.boxThickness];
    [self cardAddSegmented:@[@"Block", @"Capsule", @"Blocks", @"Gloss", @"Line", @"Ticks", @"Hollow"]
                  selected:s.hpBarStyle tag:225 action:@selector(hpStyleChanged:)];
    _hpPreview = [self cardAddPreviewMode:1 style:s.hpBarStyle colorA:s.enemyColorIdx colorB:s.allyColorIdx lineW:s.boxThickness];
    [self cardAddSlider:@"Box thickness" value:s.boxThickness min:0.5f max:5.0f fmt:@"%.1f pt" tag:220 action:@selector(boxThickChanged:)];
    [self cardAddSlider:@"Bar thickness" value:s.hpBarH min:2.0f max:10.0f fmt:@"%.1f pt" tag:222 action:@selector(hpBarHChanged:)];
    [self cardAddSlider:@"Bar width" value:s.hpBarW min:60.0f max:140.0f fmt:@"%.0f%%" tag:223 action:@selector(hpBarWChanged:)];
    [self cardEnd];
    [self finishDrillForPage:pVis index:d];

    // VISION Drill 7: Text & colour (5 Font styles + live preview + sliders + swatches)
    d = [self beginDrillForPage:pVis title:@"Text & colour" header:@"text & colour"];
    [self cardBeginCols:1];
    [self cardAddSegmented:@[@"Bold", @"Regular", @"Heavy", @"Rounded", @"Mono"]
                  selected:s.nameFontStyle tag:232 action:@selector(nameFontChanged:)];
    _namePreview = [self cardAddPreviewMode:2 style:s.nameFontStyle colorA:s.enemyColorIdx colorB:s.allyColorIdx lineW:s.boxThickness];
    [self cardAddSlider:@"Text size" value:s.nameFont min:8.0f max:18.0f fmt:@"%.0f pt" tag:230 action:@selector(nameSizeChanged:)];
    [self cardAddSlider:@"Outline thickness" value:s.nameOutline min:0.0f max:3.0f fmt:@"%.1f" tag:231 action:@selector(nameOutlineChanged:)];
    [self cardAddSwatches:@"Enemy names" selected:s.enemyColorIdx slot:0 tagBase:250 action:@selector(enemyColorTapped:)];
    [self cardAddSwatches:@"Teammate names" selected:s.allyColorIdx slot:1 tagBase:260 action:@selector(allyColorTapped:)];
    [self cardAddNote:@"First colour row: enemy names. Second row: teammate names. Monster text keeps its own fixed colour."];
    [self cardEnd];
    [self finishDrillForPage:pVis index:d];

    // VISION Drill 8: Monster style (8 Box styles + 7 HP styles + previews + swatches)
    d = [self beginDrillForPage:pVis title:@"Monster style" header:@"monster style"];
    [self cardBeginCols:1];
    [self cardAddSegmented:@[@"Outline", @"Corners", @"Rounded", @"Filled", @"3D", @"Double", @"Dashed", @"Diamond"]
                  selected:s.monBoxStyle tag:276 action:@selector(monBoxStyleChanged:)];
    _monBoxPreview = [self cardAddPreviewMode:3 style:s.monBoxStyle colorA:s.monBossColorIdx colorB:s.monCampColorIdx lineW:s.boxThickness];
    [self cardAddSegmented:@[@"Block", @"Capsule", @"Blocks", @"Gloss", @"Line", @"Ticks", @"Hollow"]
                  selected:s.monHpStyle tag:277 action:@selector(monHpStyleChanged:)];
    _monHpPreview = [self cardAddPreviewMode:4 style:s.monHpStyle colorA:s.monBossColorIdx colorB:s.monCampColorIdx lineW:s.boxThickness];
    [self cardAddSwatches:@"Boss / camps" selected:s.monBossColorIdx slot:2 tagBase:270 action:@selector(monBossColorTapped:)];
    [self cardAddSwatches:@"" selected:s.monCampColorIdx slot:3 tagBase:280 action:@selector(monCampColorTapped:)];
    [self cardEnd];
    [self finishDrillForPage:pVis index:d];

    // VISION Drill 9: Dot colours
    d = [self beginDrillForPage:pVis title:@"Dot colours" header:@"dot colours"];
    [self cardBeginCols:1];
    [self cardAddSwatches:@"Enemies" selected:s.enemyColorIdx slot:4 tagBase:290 action:@selector(enemyColorTapped:)];
    [self cardAddSwatches:@"Teammates" selected:s.allyColorIdx slot:-1 tagBase:295 action:@selector(allyColorTapped:)];
    [self cardEnd];
    [self finishDrillForPage:pVis index:d];

    // ---------------------------------------------------------------------
    // PAGE 2: AUTOMATION (8 category tiles -> drill subpages)
    // ---------------------------------------------------------------------
    int pAuto = [self startPageNamed:"AUTOMATION" title:@"Automation" subtitle:@"the mod takes the controls"];
    [self cardBeginCols:2];
    [self cardAddDrillTile:@"Auto spell" icon:@"bolt.fill" page:pAuto index:0];
    [self cardAddDrillTile:@"Auto retribution" icon:@"scope" page:pAuto index:1];
    [self cardAddDrillTile:@"Panic items" icon:@"shield.lefthalf.filled" page:pAuto index:2];
    [self cardAddDrillTile:@"Auto farm (Beta)" icon:@"leaf.fill" page:pAuto index:3];
    [self cardAddDrillTile:@"Auto retreat (Beta)" icon:@"figure.walk" page:pAuto index:4];
    [self cardAddDrillTile:@"Auto lane (Beta)" icon:@"arrow.up.right" page:pAuto index:5];
    [self cardAddDrillTile:@"Retrib tuning" icon:@"slider.horizontal.3" page:pAuto index:6];
    [self cardAddDrillTile:@"0xPOSEIDON Farm" icon:@"sparkles" page:pAuto index:7];
    [self cardEnd];
    [self finishRootPage:pAuto];

    // AUTO Drill 0: Auto spell
    d = [self beginDrillForPage:pAuto title:@"Auto spell" header:@"auto spell"];
    [self cardBeginCols:1];
    [self cardAddToggleSub:@"Auto spell" sub:@"casts whichever battle spell you have, on its own rule" icon:@"auto" on:s.autoSpell tag:600 action:@selector(switchChanged:)];
    [self cardAddSlider:@"Cast below" value:s.aspellHpPct min:5.0f max:65.0f fmt:@"%.0f%% HP" tag:620 action:@selector(aspellHpChanged:)];
    [self cardAddNote:@"Execute: enemy under 30% in range. Aegis: low HP with enemy near. Flicker/Sprint: when Auto retreat runs."];
    [self cardEnd];
    [self finishDrillForPage:pAuto index:d];

    // AUTO Drill 1: Auto retribution
    d = [self beginDrillForPage:pAuto title:@"Auto retribution" header:@"auto retribution"];
    [self cardBeginCols:2];
    [self cardAddChip:@"Auto retribution" icon:@"auto" on:s.autoRetrib tag:601 action:@selector(switchChanged:)];
    [self cardAddChip:@"Only if enemy near" icon:@"target" on:s.retribEnemyNear tag:608 action:@selector(switchChanged:)];
    [self cardAddChip:@"Lord" icon:@"target" on:s.retribLord tag:602 action:@selector(switchChanged:)];
    [self cardAddChip:@"Turtle" icon:@"target" on:s.retribTurtle tag:609 action:@selector(switchChanged:)];
    [self cardAddChip:@"Blue buff (2005)" icon:@"target" on:s.retribBlueBuff tag:603 action:@selector(switchChanged:)];
    [self cardAddChip:@"Red buff (2004)" icon:@"target" on:s.retribRedBuff tag:611 action:@selector(switchChanged:)];
    [self cardAddChip:@"Jungle creeps" icon:@"target" on:s.retribCreeps tag:612 action:@selector(switchChanged:)];
    [self cardAddSlider:@"Lethal margin" value:s.retribMargin min:0.90f max:1.30f fmt:@"%.2f" tag:610 action:@selector(retribMarginChanged:)];
    [self cardEnd];
    [self finishDrillForPage:pAuto index:d];

    // AUTO Drill 2: Panic items
    d = [self beginDrillForPage:pAuto title:@"Panic items" header:@"Panic items"];
    [self cardBeginCols:1];
    [self cardAddToggleSub:@"Auto sell and buy" sub:@"spends REAL gold - the server sees it" icon:@"auto" on:s.panicItems tag:900 action:@selector(switchChanged:)];
    [self cardAddSlider:@"Trigger at HP" value:s.panicHpPct min:5.0f max:60.0f fmt:@"%.0f%%" tag:901 action:@selector(panicHpChanged:)];
    [self cardAddNote:@"Buys in order: Immortality, then Winter Crown, then Rose Gold Meteor."];
    [self cardEnd];
    [self finishDrillForPage:pAuto index:d];

    // AUTO Drill 3: Auto farm (Beta)
    d = [self beginDrillForPage:pAuto title:@"Auto farm (Beta)" header:@"auto farm (beta)"];
    [self cardBeginCols:1];
    [self cardAddToggleSub:@"Auto farm" sub:@"clears camps with your hero's own skills" icon:@"auto" on:s.autoFarm tag:606 action:@selector(switchChanged:)];
    [self cardAddToggleSub:@"Invade enemy jungle" sub:@"only once your own side is clear" icon:@"target" on:s.invadeEnemyJungle tag:613 action:@selector(switchChanged:)];
    [self cardEnd];
    [self finishDrillForPage:pAuto index:d];

    // AUTO Drill 4: Auto retreat (Beta)
    d = [self beginDrillForPage:pAuto title:@"Auto retreat (Beta)" header:@"auto retreat (beta)"];
    [self cardBeginCols:1];
    [self cardAddToggleSub:@"Retreat when hurt" sub:@"walks away from an enemy hero toward home" icon:@"shield" on:s.autoRetreat tag:604 action:@selector(switchChanged:)];
    [self cardAddSlider:@"Retreat below" value:s.retreatHpPct min:10.0f max:60.0f fmt:@"%.0f%% HP" tag:621 action:@selector(retreatHpChanged:)];
    [self cardAddNote:@"Needs ESP on. Triggers below the HP line with an enemy HERO near. Releases when you touch the stick or recover."];
    [self cardEnd];
    [self finishDrillForPage:pAuto index:d];

    // AUTO Drill 5: Auto lane (Beta)
    d = [self beginDrillForPage:pAuto title:@"Auto lane (Beta)" header:@"auto lane (beta)"];
    [self cardBeginCols:1];
    [self cardAddToggleSub:@"Hold the lane" sub:@"stands with your wave, hits it, stays out of tower range" icon:@"auto" on:s.autoLane tag:605 action:@selector(switchChanged:)];
    [self cardAddToggleSub:@"Secure last hits" sub:@"swings only when the hit should kill the minion" icon:@"target" on:s.secureLastHits tag:614 action:@selector(switchChanged:)];
    [self cardEnd];
    [self finishDrillForPage:pAuto index:d];

    // AUTO Drill 6: Retrib tuning
    d = [self beginDrillForPage:pAuto title:@"Retrib tuning" header:@"retribution tuning"];
    [self cardBeginCols:1];
    [self cardAddSlider:@"Enemy range" value:s.retribEnemyRange min:4.0f max:20.0f fmt:@"%.0f" tag:622 action:@selector(retribEnemyRangeChanged:)];
    [self cardAddSlider:@"Cast range" value:s.retribCastRange min:3.0f max:12.0f fmt:@"%.1f" tag:623 action:@selector(retribRangeChanged:)];
    [self cardEnd];
    [self finishDrillForPage:pAuto index:d];

    // AUTO Drill 7: 0xPOSEIDON Farm
    d = [self beginDrillForPage:pAuto title:@"0xPOSEIDON Farm" header:@"0xposeidon farm"];
    [self cardBeginCols:1];
    [self cardAddToggleSub:@"Auto harvest" sub:@"taps a plot that has a crop on it" icon:@"auto" on:s.autoFarmHarvest tag:607 action:@selector(switchChanged:)];
    [self cardAddToggleSub:@"Auto replant" sub:@"taps an open, empty plot to plant again" icon:@"auto" on:s.autoFarmReplant tag:615 action:@selector(switchChanged:)];
    [self cardEnd];
    [self finishDrillForPage:pAuto index:d];

    // ---------------------------------------------------------------------
    // PAGE 3: HEROES (All 133 MLBB Heroes with portrait tiles + search)
    // ---------------------------------------------------------------------
    int pHero = [self startPageNamed:"HEROES" title:@"Heroes" subtitle:@"combos and tuning for every hero"];
    _heroRoster = _rootScroll[pHero];

    [self cardBeginCols:1];
    _heroRosterBox = _curBox;
    _heroSearch = [[UITextField alloc] initWithFrame:CGRectMake(10.0, _gridY, w - 44.0, 32.0)];
    _heroSearch.attributedPlaceholder = [[NSAttributedString alloc] initWithString:@"Search heroes"
                                                                        attributes:@{NSForegroundColorAttributeName: PMuted()}];
    _heroSearch.textColor = PIvory(1.0);
    _heroSearch.backgroundColor = PChipOffBg();
    _heroSearch.layer.cornerRadius = 8.0;
    _heroSearch.layer.borderWidth = 1.0;
    _heroSearch.layer.borderColor = PGold(0.24).CGColor;
    _heroSearch.font = [UIFont systemFontOfSize:12.0];
    _heroSearch.clearButtonMode = UITextFieldViewModeWhileEditing;
    _heroSearch.returnKeyType = UIReturnKeySearch;
    _heroSearch.autocorrectionType = UITextAutocorrectionTypeNo;
    _heroSearch.delegate = self;

    UIView* leftPad = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 28.0, 32.0)];
    UIImageView* mag = [[UIImageView alloc] initWithFrame:CGRectMake(8.0, 9.0, 14.0, 14.0)];
    mag.contentMode = UIViewContentModeScaleAspectFit;
    mag.tintColor = PMuted();
    mag.image = MenuSF(@"magnifyingglass", 12.0);
    [leftPad addSubview:mag];
    _heroSearch.leftView = leftPad;
    _heroSearch.leftViewMode = UITextFieldViewModeAlways;
    [_heroSearch addTarget:self action:@selector(heroSearchChanged:) forControlEvents:UIControlEventEditingChanged];
    [_curBox addSubview:_heroSearch];
    _gridY += 40.0;
    _heroGridStartY = _gridY;

    _heroNoResults = [[UILabel alloc] initWithFrame:CGRectMake(10.0, _gridY + 12.0, w - 44.0, 22.0)];
    _heroNoResults.text = @"No matching heroes";
    _heroNoResults.textAlignment = NSTextAlignmentCenter;
    _heroNoResults.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightMedium];
    _heroNoResults.textColor = PMuted();
    _heroNoResults.hidden = YES;
    [_curBox addSubview:_heroNoResults];

    CGFloat innerW = w - 44.0;
    int cols = MAX(4, (int)(innerW / 76.0));
    CGFloat slotW = innerW / (CGFloat)cols;
    CGFloat tileSz = 54.0;
    int hIdx = 0;
    for (const auto& h : Poseidon::Features::HeroCatalog()) {
        int col = hIdx % cols;
        int row = hIdx / cols;
        CGFloat cx = 10.0 + col * slotW + (slotW - tileSz) * 0.5;
        CGFloat cy = _heroGridStartY + row * 76.0;

        NSString* hName = [NSString stringWithUTF8String:h.name];
        UIImage* portrait = PoseidonHeroPortrait(h.heroId, hName);

        UIButton* hb = [UIButton buttonWithType:UIButtonTypeCustom];
        hb.frame = CGRectMake(cx, cy, tileSz, tileSz);
        hb.tag = h.heroId;
        hb.accessibilityLabel = hName;
        hb.backgroundColor = PChipOffBg();
        hb.layer.cornerRadius = 10.0;
        hb.clipsToBounds = YES;
        hb.layer.borderWidth = 1.0;
        hb.layer.borderColor = PGold(0.32).CGColor;
        if (portrait) {
            [hb setBackgroundImage:portrait forState:UIControlStateNormal];
        }
        [hb addTarget:self action:@selector(heroPickTapped:) forControlEvents:UIControlEventTouchUpInside];
        [_curBox addSubview:hb];
        [_heroGridButtons addObject:hb];

        UILabel* hl = [[UILabel alloc] initWithFrame:CGRectMake(10.0 + col * slotW, cy + tileSz + 2.0, slotW, 14.0)];
        hl.text = hName;
        hl.textAlignment = NSTextAlignmentCenter;
        hl.font = [UIFont systemFontOfSize:9.5 weight:UIFontWeightSemibold];
        hl.textColor = PIvory(0.92);
        hl.lineBreakMode = NSLineBreakByTruncatingTail;
        [_curBox addSubview:hl];
        [_heroGridLabels addObject:hl];
        ++hIdx;
    }
    int totalRows = (hIdx + cols - 1) / cols;
    _gridY = _heroGridStartY + totalRows * 76.0 + 4.0;
    [self cardEnd];
    [self finishRootPage:pHero];

    // Hero Detail View (shown ONLY after tapping a hero)
    _heroDetail = [[UIScrollView alloc] initWithFrame:_card.bounds];
    _heroDetail.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _heroDetail.showsVerticalScrollIndicator = YES;
    _heroDetail.alwaysBounceVertical = YES;
    _heroDetail.hidden = YES;
    [_card addSubview:_heroDetail];

    _heroDetailContent = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 460.0)];
    _heroDetailContent.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [_heroDetail addSubview:_heroDetailContent];
    [self buildHeroDetailViews:w];

    // ---------------------------------------------------------------------
    // PAGE 4: DRAFT (Who is picking / Draw on game screen)
    // ---------------------------------------------------------------------
    int pDraft = [self startPageNamed:"DRAFT" title:@"Room Info" subtitle:@"Who is picking"];
    [self cardBeginCols:2];
    [self cardAddDrillTile:@"Who is picking" icon:@"person.2.fill" page:pDraft index:0];
    [self cardAddDrillTile:@"Draw on screen" icon:@"eye.fill" page:pDraft index:1];
    [self cardAddButton:@"Close menu" icon:@"xmark" filled:NO tag:1205 action:@selector(closeMenu)];
    [self cardEnd];
    [self finishRootPage:pDraft];

    d = [self beginDrillForPage:pDraft title:@"Who is picking" header:@"Room Info"];
    [self cardBeginCols:1];
    ZDraftView* dv = [[ZDraftView alloc] initWithFrame:CGRectMake(10.0, _gridY, w - 44.0, 212.0)];
    [_curBox addSubview:dv];
    _gridY += 218.0;
    [self cardEnd];
    [self finishDrillForPage:pDraft index:d];

    d = [self beginDrillForPage:pDraft title:@"Draw on screen" header:@"on-screen copy"];
    [self cardBeginCols:1];
    [self cardAddToggleSub:@"Draw on game screen" sub:@"two panels at the screen edges" icon:@"eye" on:s.draftDrawOnScreen tag:1200 action:@selector(switchChanged:)];
    [self cardEnd];
    [self finishDrillForPage:pDraft index:d];

    // ---------------------------------------------------------------------
    // PAGE 5: SYSTEM (9 tiles grouped into General / device / More settings)
    // ---------------------------------------------------------------------
    int pSys = [self startPageNamed:"SYSTEM" title:@"System" subtitle:@"app, account and device"];
    [self addSectionHeader:@"General"];
    [self cardBeginCols:2];
    [self cardAddDrillTile:@"Menu language" icon:@"globe" page:pSys index:0];
    [self cardAddDrillTile:@"Privacy" icon:@"shield.lefthalf.filled" page:pSys index:1];
    [self cardAddDrillTile:@"About this mod" icon:@"info.circle" page:pSys index:2];
    [self cardAddDrillTile:@"My hero setups" icon:@"person.crop.circle" page:pSys index:3];
    [self cardEnd];

    [self addSectionHeader:@"device"];
    [self cardBeginCols:2];
    [self cardAddDrillTile:@"My phone" icon:@"iphone" page:pSys index:4];
    [self cardAddDrillTile:@"Frame rate" icon:@"gauge.with.needle.fill" page:pSys index:5];
    [self cardEnd];

    [self addSectionHeader:@"More settings"];
    [self cardBeginCols:2];
    [self cardAddDrillTile:@"Lag switch" icon:@"wifi.exclamationmark" page:pSys index:6];
    [self cardAddDrillTile:@"Friends" icon:@"person.2.fill" page:pSys index:7];
    [self cardAddDrillTile:@"Skins" icon:@"photo.on.rectangle" page:pSys index:8];
    [self cardEnd];
    [self finishRootPage:pSys];

    // SYSTEM Drill 0: Menu language
    d = [self beginDrillForPage:pSys title:@"Menu language" header:@"language"];
    [self cardBeginCols:1];
    [self cardAddButton:@"Menu language: English" icon:@"globe" filled:YES tag:1011 action:@selector(langChanged:)];
    [self cardAddNote:@"Applies when you close and reopen the menu."];
    [self cardEnd];
    [self finishDrillForPage:pSys index:d];

    // SYSTEM Drill 1: Privacy
    d = [self beginDrillForPage:pSys title:@"Privacy" header:@"privacy and account"];
    [self cardBeginCols:1];
    [self cardAddToggleSub:@"Streamer mode" sub:@"hides the overlay and the player names" icon:@"shield" on:s.streamerMode tag:1003 action:@selector(switchChanged:)];
    [self cardAddToggleSub:@"Hide from capture" sub:@"visible to you, absent from screenshots" icon:@"shield" on:s.hideFromCapture tag:1004 action:@selector(switchChanged:)];
    [self cardAddButton:@"FORCE LOGOUT + WIPE ALL DATA" icon:@"trash.fill" filled:NO tag:1012 action:@selector(wipeAccountTapped:)];
    [self cardAddNote:@"Clears local game data and saved logins, then closes the game."];
    [self cardEnd];
    [self finishDrillForPage:pSys index:d];

    // SYSTEM Drill 2: About this mod
    d = [self beginDrillForPage:pSys title:@"About this mod" header:@"status"];
    [self cardBeginCols:1];
    [self cardAddInfoRow:@"Mod" value:@"0xposeidon v1.0"];
    [self cardAddInfoRow:@"Edition" value:@"FULL"];
    [self cardAddInfoRow:@"License" value:@"ACTIVE"];
    [self cardEnd];
    [self finishDrillForPage:pSys index:d];

    // SYSTEM Drill 3: My hero setups
    d = [self beginDrillForPage:pSys title:@"My hero setups" header:@"per-hero profiles"];
    [self cardBeginCols:1];
    [self cardAddButton:@"Save hero profile" icon:@"square.and.arrow.down.fill" filled:YES tag:701 action:@selector(heroProfSaveTapped:)];
    [self cardAddButton:@"Clear hero profile" icon:@"trash.fill" filled:NO tag:702 action:@selector(heroProfClearTapped:)];
    [self cardAddNote:@"Pick a hero on the HEROES tab, tune its settings, then press Save hero profile."];
    [self cardEnd];
    [self finishDrillForPage:pSys index:d];

    // SYSTEM Drill 4: My phone
    struct utsname uts{};
    uname(&uts);
    NSString* hw = [NSString stringWithUTF8String:uts.machine];
    NSString* iosVer = [UIDevice currentDevice].systemVersion;
    d = [self beginDrillForPage:pSys title:@"My phone" header:@"device"];
    [self cardBeginCols:1];
    [self cardAddInfoRow:@"Hardware" value:hw];
    [self cardAddInfoRow:@"iOS Version" value:iosVer];
    [self cardAddToggleSub:@"Light repaint" sub:@"redraw only where the ESP is" icon:@"speed" on:s.lightRepaint tag:1006 action:@selector(switchChanged:)];
    [self cardEnd];
    [self finishDrillForPage:pSys index:d];

    // SYSTEM Drill 5: Frame rate
    d = [self beginDrillForPage:pSys title:@"Frame rate" header:@"frame rate"];
    [self cardBeginCols:1];
    [self cardAddToggleSub:@"Force high FPS" sub:@"asks the game for the target below" icon:@"speed" on:s.forceHighFps tag:1000 action:@selector(switchChanged:)];
    [self cardAddToggleSub:@"Show FPS counter" sub:@"draws your real frame rate at the bottom of the screen" icon:@"device" on:s.showFpsCounter tag:1001 action:@selector(switchChanged:)];
    [self cardAddButton:[NSString stringWithFormat:@"Target: %d FPS", s.fpsTarget] icon:@"gauge.with.needle.fill" filled:NO tag:1002 action:@selector(fpsTargetTapped:)];
    [self cardEnd];
    [self finishDrillForPage:pSys index:d];

    // SYSTEM Drill 6: Lag switch
    d = [self beginDrillForPage:pSys title:@"Lag switch" header:@"lag switch"];
    [self cardBeginCols:1];
    [self cardAddToggleSub:@"Enable lag switch" sub:@"drops packets to game server (use sparingly)" icon:@"speed" on:s.lagSwitchOn tag:1005 action:@selector(lagSwitchToggled:)];
    [self cardAddSlider:@"Duration (seconds)" value:s.lagDuration min:0.5f max:8.0f fmt:@"%.1f" tag:1007 action:@selector(lagDurationChanged:)];
    [self cardEnd];
    [self finishDrillForPage:pSys index:d];

    // SYSTEM Drill 7: Friends
    d = [self beginDrillForPage:pSys title:@"Friends" header:@"friends"];
    [self cardBeginCols:1];
    [self cardAddNote:@"Open the FRIENDS screen in-game before using bulk friend actions."];
    [self cardAddButton:@"Browse friends helper" icon:@"person.2.fill" filled:NO tag:1008 action:@selector(aboutBuildTapped:)];
    [self cardEnd];
    [self finishDrillForPage:pSys index:d];

    // SYSTEM Drill 8: Skins
    d = [self beginDrillForPage:pSys title:@"Skins" header:@"custom skin injection"];
    [self cardBeginCols:1];
    [self cardAddButton:@"Browse skins and images" icon:@"photo.on.rectangle" filled:YES tag:1010 action:@selector(skinCatalogTapped:)];
    [self cardAddNote:@"Injects visual skin assets locally on device."];
    [self cardEnd];
    [self finishDrillForPage:pSys index:d];
}

// --- Hero Detail Section Builder (All 14 Zetta Sections) ---
static BOOL HeroSectionApplies(int secIdx, int heroId) {
    // Generic sections shown for all heroes: Combo(0), Manual row(1), Combo behaviour(2),
    // Redirect on release(3), Aimed basic attack(5), Battle spell(7)
    switch (secIdx) {
        case 4: return (heroId == 95 || heroId == 105); // 4th skill: Yu Zhong, Beatrix
        case 6: return (heroId == 63);                  // Selena forms
        case 8: return (heroId == 75);                  // Kadita - flicker
        case 9: return (heroId == 115);                 // Xavier - kill steal
        case 10: return (heroId == 71);                 // Kimmy - auto basic
        case 11: return (heroId == 84);                 // Ling Auto Blade
        case 12: return (heroId == 32);                 // Johnson - auto car
        case 13: return (heroId == 10 || heroId == 63 || heroId == 119); // Franco / Selena / Novaria
        default: return YES;
    }
}

- (void)buildHeroDetailViews:(CGFloat)w {
    Poseidon::Settings& s = Poseidon::Settings::Shared();

    UIButton* backToRoster = [UIButton buttonWithType:UIButtonTypeSystem];
    backToRoster.frame = CGRectMake(12.0, 10.0, 148.0, 28.0);
    backToRoster.backgroundColor = PGold(0.14);
    backToRoster.layer.cornerRadius = 8.0;
    backToRoster.layer.borderWidth = 1.0;
    backToRoster.layer.borderColor = PGold(0.45).CGColor;
    backToRoster.tintColor = PGold(1.0);
    backToRoster.titleLabel.font = [UIFont systemFontOfSize:11.0 weight:UIFontWeightBold];
    UIImage* chev = MenuSF(@"chevron.left", 10.5);
    if (chev) [backToRoster setImage:chev forState:UIControlStateNormal];
    [backToRoster setTitle:@" Pick another hero" forState:UIControlStateNormal];
    [backToRoster addTarget:self action:@selector(heroBackTapped:) forControlEvents:UIControlEventTouchUpInside];
    [_heroDetailContent addSubview:backToRoster];

    _heroSelBadge = [[UIImageView alloc] initWithFrame:CGRectMake(12.0, 44.0, 46.0, 46.0)];
    _heroSelBadge.layer.cornerRadius = 9.0;
    _heroSelBadge.clipsToBounds = YES;
    _heroSelBadge.layer.borderWidth = 1.0;
    _heroSelBadge.layer.borderColor = PGold(0.45).CGColor;
    _heroSelBadge.contentMode = UIViewContentModeScaleAspectFill;
    [_heroDetailContent addSubview:_heroSelBadge];

    _heroSelNameLbl = [[UILabel alloc] initWithFrame:CGRectMake(66.0, 45.0, w - 80.0, 20.0)];
    _heroSelNameLbl.font = [UIFont boldSystemFontOfSize:15.5];
    _heroSelNameLbl.textColor = PIvory(1.0);
    [_heroDetailContent addSubview:_heroSelNameLbl];

    _heroComboLbl = [[UILabel alloc] initWithFrame:CGRectMake(66.0, 66.0, w - 80.0, 26.0)];
    _heroComboLbl.font = [UIFont systemFontOfSize:10.5 weight:UIFontWeightSemibold];
    _heroComboLbl.textColor = PGold(1.0);
    _heroComboLbl.numberOfLines = 2;
    [_heroDetailContent addSubview:_heroComboLbl];

    _heroSecMenu = [[UIView alloc] initWithFrame:CGRectMake(0, 98.0, w, 340.0)];
    [_heroDetailContent addSubview:_heroSecMenu];

    const char* titles[] = {
        "Combo", "Manual row", "Combo behaviour", "Redirect on release",
        "4th skill", "Aimed basic attack", "Selena forms", "Battle spell",
        "Flicker", "Kill steal", "Auto basic", "Ling blade",
        "Johnson car", "Auto aim"
    };
    const char* icons[] = {
        "bolt.fill", "square.grid.2x2.fill", "slider.horizontal.3", "arrow.triangle.branch",
        "4.circle.fill", "scope", "sparkles", "flame.fill",
        "wand.and.stars", "bolt.circle.fill", "repeat", "hurricane",
        "car.fill", "target"
    };
    _heroSecCount = 14;

    _heroSecMenuCard = [[UIView alloc] initWithFrame:CGRectMake(12.0, 0.0, w - 24.0, 200.0)];
    _heroSecMenuCard.backgroundColor = PCardBg();
    _heroSecMenuCard.layer.cornerRadius = 12.0;
    _heroSecMenuCard.layer.borderWidth = 1.0;
    _heroSecMenuCard.layer.borderColor = PGold(0.24).CGColor;
    [_heroSecMenu addSubview:_heroSecMenuCard];

    for (int i = 0; i < _heroSecCount; ++i) {
        UIButton* tb = [UIButton buttonWithType:UIButtonTypeCustom];
        tb.tag = i;
        tb.backgroundColor = PChipOffBg();
        tb.layer.cornerRadius = 9.0;
        tb.layer.borderWidth = 1.0;
        tb.layer.borderColor = PGold(0.24).CGColor;

        UIImageView* iv = [[UIImageView alloc] initWithFrame:CGRectMake(10.0, 10.0, 16.0, 16.0)];
        iv.contentMode = UIViewContentModeScaleAspectFit;
        iv.tintColor = PGold(0.95);
        iv.image = MenuSF([NSString stringWithUTF8String:icons[i]], 12.0);
        [tb addSubview:iv];

        UILabel* l = [[UILabel alloc] initWithFrame:CGRectMake(32.0, 0.0, 140.0, 36.0)];
        l.tag = 91;
        l.text = [NSString stringWithUTF8String:titles[i]];
        l.font = [UIFont systemFontOfSize:11.0 weight:UIFontWeightSemibold];
        l.textColor = PIvory(0.95);
        [tb addSubview:l];

        UIImageView* ch = [[UIImageView alloc] initWithFrame:CGRectMake(10.0, 11.0, 14.0, 14.0)];
        ch.tag = 92;
        ch.contentMode = UIViewContentModeScaleAspectFit;
        ch.tintColor = PGold(0.75);
        ch.image = MenuSF(@"chevron.right", 11.0);
        [tb addSubview:ch];

        [tb addTarget:self action:@selector(heroSecTileTapped:) forControlEvents:UIControlEventTouchUpInside];
        [_heroSecMenuCard addSubview:tb];
        _heroSecTile[i] = tb;
    }

    for (int i = 0; i < _heroSecCount; ++i) {
        _heroSecTitle[i] = [NSString stringWithUTF8String:titles[i]];
        UIView* sec = [[UIView alloc] initWithFrame:CGRectMake(0, 98.0, w, 340.0)];
        sec.hidden = YES;
        [_heroDetailContent addSubview:sec];
        _heroSecBox[i] = sec;

        _buildTarget = sec;
        _buildY = 0.0;

        UIButton* sb = [UIButton buttonWithType:UIButtonTypeSystem];
        sb.frame = CGRectMake(12.0, 0.0, 112.0, 28.0);
        sb.backgroundColor = PGold(0.14);
        sb.layer.cornerRadius = 8.0;
        sb.layer.borderWidth = 1.0;
        sb.layer.borderColor = PGold(0.45).CGColor;
        sb.tintColor = PGold(1.0);
        sb.titleLabel.font = [UIFont systemFontOfSize:11.0 weight:UIFontWeightBold];
        if (chev) [sb setImage:chev forState:UIControlStateNormal];
        [sb setTitle:@" Sections" forState:UIControlStateNormal];
        [sb addTarget:self action:@selector(heroSectionBackTapped:) forControlEvents:UIControlEventTouchUpInside];
        [sec addSubview:sb];
        _buildY = 34.0;

        [self cardBeginCols:2];
        switch (i) {
            case 0: // Combo
                [self cardAddChip:@"Enable combo" icon:@"auto" on:s.comboEnabled tag:800 action:@selector(switchChanged:)];
                [self cardAddChip:@"Ignore invisible" icon:@"eye" on:s.ignoreInvisible tag:804 action:@selector(switchChanged:)];
                [self cardAddChip:@"ULT in combo" icon:@"auto" on:s.ultInCombo tag:803 action:@selector(switchChanged:)];
                [self cardAddSegmented:@[@"Closest", @"Lowest HP", @"Manual"] selected:s.comboLockChoice tag:807 action:@selector(comboLockModeChanged:)];
                break;
            case 1: // Manual row
                [self cardAddChip:@"Arrange button" icon:@"settings" on:s.comboArrange tag:805 action:@selector(comboArrangeToggle:)];
                [self cardAddSlider:@"Button size" value:s.comboSize min:32.0f max:76.0f fmt:@"%.0f" tag:811 action:@selector(comboSizeChanged:)];
                [self cardAddSlider:@"Row X" value:s.comboRowX min:0.0f max:800.0f fmt:@"%.0f" tag:812 action:@selector(clRowXChanged:)];
                [self cardAddSlider:@"Row Y" value:s.comboRowY min:0.0f max:400.0f fmt:@"%.0f" tag:813 action:@selector(clRowYChanged:)];
                break;
            case 2: // Combo behaviour
                [self cardAddChip:@"Fast combo" icon:@"speed" on:s.fastCombo tag:801 action:@selector(switchChanged:)];
                [self cardAddChip:@"Auto-fire on cast" icon:@"auto" on:s.comboAutoFire tag:808 action:@selector(switchChanged:)];
                [self cardAddToggleSub:@"Hard focus" sub:@"also set the game's real target, not just the highlight" icon:@"target" on:s.hardFocus tag:802 action:@selector(switchChanged:)];
                [self cardAddSlider:@"Combo delay" value:s.comboGapMul min:0.3f max:2.0f fmt:@"%.2fx" tag:810 action:@selector(comboGapMulChanged:)];
                break;
            case 3: // Redirect on release
                [self cardAddButton:[NSString stringWithFormat:@"Target: %s", Poseidon::PriorityTitle(s.aimPriority)]
                               icon:@"scope" filled:YES tag:826 action:@selector(aimbotPriority:)];
                [self cardAddSlider:@"Range" value:s.relAimRange min:6.0f max:24.0f fmt:@"%.0f" tag:825 action:@selector(relAimRangeChanged:)];
                [self cardAddChip:@"Skill 1" icon:@"target" on:s.relAimS1 tag:820 action:@selector(switchChanged:)];
                [self cardAddChip:@"Skill 2" icon:@"target" on:s.relAimS2 tag:821 action:@selector(switchChanged:)];
                [self cardAddChip:@"Skill 3 / ultimate" icon:@"target" on:s.relAimS3 tag:822 action:@selector(switchChanged:)];
                break;
            case 4: // 4th skill
                [self cardAddChip:@"Ultimate (4th slot)" icon:@"target" on:s.relAimS4 tag:823 action:@selector(switchChanged:)];
                [self cardAddNote:@"Applies to heroes with an observed 4th active skill button."];
                break;
            case 5: // Aimed basic attack
                [self cardAddChip:@"Basic attack" icon:@"target" on:s.relAimBasic tag:824 action:@selector(switchChanged:)];
                break;
            case 6: // Selena forms
                [self cardAddChip:@"Abyssal skill 1" icon:@"target" on:s.selenaAbyssalS1 tag:840 action:@selector(switchChanged:)];
                [self cardAddChip:@"Abyssal ultimate" icon:@"target" on:s.selenaAbyssalUlt tag:841 action:@selector(switchChanged:)];
                [self cardAddNote:@"Abyssal S2 dash is held back for safety."];
                break;
            case 7: // Battle spell
                [self cardAddToggleSub:@"Spell in combo" sub:@"allow battle spell steps in combos" icon:@"auto" on:s.spellInCombo tag:806 action:@selector(switchChanged:)];
                break;
            case 8: // Kadita - flicker
                [self cardAddToggleSub:@"Flicker combo" sub:@"use her second button inside the combo" icon:@"auto" on:s.kaditaFlicker tag:832 action:@selector(switchChanged:)];
                break;
            case 9: // Xavier - kill steal
                [self cardAddToggleSub:@"Kill steal" sub:@"fires ult at lowest HP enemy under 19%, anywhere on map" icon:@"target" on:s.xavierKillSteal tag:833 action:@selector(switchChanged:)];
                break;
            case 10: // Kimmy - auto basic
                [self cardAddToggleSub:@"Auto basic attack" sub:@"Phantom's attack component, cast every 0.30s" icon:@"auto" on:s.kimmyAutoBasic tag:831 action:@selector(switchChanged:)];
                [self cardAddToggleSub:@"Auto fire nearby" sub:@"only fire while an enemy hero is in reach" icon:@"target" on:s.kimmyAutoFireNearby tag:842 action:@selector(switchChanged:)];
                break;
            case 11: // Ling Auto Blade
                [self cardAddChip:@"Enable Ling Auto Aim at Blade" icon:@"auto" on:s.lingAutoBlade tag:830 action:@selector(switchChanged:)];
                [self cardAddToggleSub:@"Blade landing ESP" sub:@"marks where the ult blades land" icon:@"eye" on:s.lingBladeEsp tag:843 action:@selector(switchChanged:)];
                break;
            case 12: // Johnson - auto car
                [self cardAddToggleSub:@"Auto Johnson (car)" sub:@"tap an enemy card to ram it, or ROAM / HEAL" icon:@"speed" on:s.johnsonAutoCar tag:834 action:@selector(switchChanged:)];
                [self cardAddToggleSub:@"Show route line" sub:@"draw the path the car is driving" icon:@"eye" on:s.johnsonShowRoute tag:844 action:@selector(switchChanged:)];
                break;
            case 13: // Auto aim (Franco / Selena / Novaria)
                [self cardAddToggleSub:@"Auto aim" sub:@"Franco hook / Selena arrow - leads the target" icon:@"target" on:s.skillshotAimOn tag:500 action:@selector(switchChanged:)];
                [self cardAddToggleSub:@"Remember who dodges" sub:@"prefers enemies who do not dodge your hook" icon:@"auto" on:s.hookRememberDodgers tag:501 action:@selector(switchChanged:)];
                [self cardAddSlider:@"Range" value:s.hookRange min:5.0f max:25.0f fmt:@"%.0f" tag:502 action:@selector(hookRangeChanged:)];
                [self cardAddSlider:@"Projectile speed" value:s.hookSpeed min:5.0f max:35.0f fmt:@"%.0f" tag:503 action:@selector(hookSpeedChanged:)];
                break;
        }
        [self cardEnd];
        sec.frame = CGRectMake(0, 98.0, w, _buildY + 12.0);
    }
}

- (void)relayoutHeroSectionTilesForHero:(int)heroId {
    CGFloat innerW = _heroSecMenuCard.bounds.size.width - 20.0;
    CGFloat cellW = (innerW - 8.0) * 0.5;
    int vis = 0;
    for (int i = 0; i < _heroSecCount; ++i) {
        BOOL show = HeroSectionApplies(i, heroId);
        UIButton* tb = _heroSecTile[i];
        tb.hidden = !show;
        if (show) {
            int col = vis % 2;
            int row = vis / 2;
            CGFloat cx = 10.0 + col * (cellW + 8.0);
            CGFloat cy = 10.0 + row * 42.0;
            tb.frame = CGRectMake(cx, cy, cellW, 36.0);
            [tb viewWithTag:91].frame = CGRectMake(32.0, 0.0, cellW - 54.0, 36.0);
            [tb viewWithTag:92].frame = CGRectMake(cellW - 22.0, 11.0, 14.0, 14.0);
            ++vis;
        }
    }
    int rows = (vis + 1) / 2;
    CGFloat cardH = MAX(56.0, rows * 42.0 + 14.0);
    CGRect cf = _heroSecMenuCard.frame;
    cf.size.height = cardH;
    _heroSecMenuCard.frame = cf;
    CGRect mf = _heroSecMenu.frame;
    mf.size.height = cardH + 6.0;
    _heroSecMenu.frame = mf;
}

- (void)layoutSidebarTabs {
    UILabel* modLbl = [[UILabel alloc] initWithFrame:CGRectMake(14.0, 6.0, 100.0, 12.0)];
    modLbl.font = [UIFont systemFontOfSize:8.5 weight:UIFontWeightBold];
    modLbl.textColor = PMuted();
    modLbl.attributedText = [[NSAttributedString alloc] initWithString:@"MODULES"
                                                            attributes:@{NSKernAttributeName: @1.2}];
    [_tabSidebar addSubview:modLbl];

    CGFloat y = 24.0;
    for (int i = 0; i < _pageCount; ++i) {
        UIButton* b = [UIButton buttonWithType:UIButtonTypeCustom];
        b.frame = CGRectMake(8.0, y, 112.0, 30.0);
        b.tag = i;

        UIImageView* iv = [[UIImageView alloc] initWithFrame:CGRectMake(10.0, 8.5, 13.0, 13.0)];
        iv.tag = 901;
        iv.contentMode = UIViewContentModeScaleAspectFit;
        iv.image = MenuSF(TabSFName(_pageName[i]), 11.0);
        iv.tintColor = PMuted();
        iv.userInteractionEnabled = NO;
        [b addSubview:iv];

        UILabel* tl = [[UILabel alloc] initWithFrame:CGRectMake(28.0, 0.0, 80.0, 30.0)];
        tl.tag = 902;
        tl.text = _pageName[i];
        tl.font = [UIFont systemFontOfSize:10.0 weight:UIFontWeightBold];
        tl.textColor = PMuted();
        [b addSubview:tl];

        [b addTarget:self action:@selector(tabTapped:) forControlEvents:UIControlEventTouchUpInside];
        [_tabSidebar addSubview:b];
        [_tabButtons addObject:b];
        y += 34.0;
    }
    _tabSidebar.contentSize = CGSizeMake(128.0, y + 10.0);
}

- (void)hideAllCardViews {
    for (int p = 0; p < _pageCount; ++p) {
        _rootScroll[p].hidden = YES;
        for (int d = 0; d < _drillCount[p]; ++d) {
            _drillScroll[p][d].hidden = YES;
        }
    }
    _heroDetail.hidden = YES;
}

- (void)showPage:(int)idx {
    if (idx < 0 || idx >= _pageCount) return;
    _curPage = idx;
    [self drillShow:idx index:-1];
    for (int i = 0; i < _pageCount; ++i) {
        UIButton* b = _tabButtons[i];
        UIImageView* iv = (UIImageView*)[b viewWithTag:901];
        UILabel* tl = (UILabel*)[b viewWithTag:902];
        iv.tintColor = (i == idx) ? PGold(1.0) : PMuted();
        tl.textColor = (i == idx) ? PIvory(1.0) : PMuted();
        if (i == idx) {
            [UIView animateWithDuration:0.18 animations:^{
                self->_tabHighlight.frame = b.frame;
                self->_tabIndicator.frame = CGRectMake(7.0, b.frame.origin.y + 5.0, 3.0, 20.0);
            }];
            [_tabSidebar scrollRectToVisible:CGRectInset(b.frame, 0, -10) animated:YES];
        }
    }
}

- (void)drillShow:(int)pageIdx index:(int)subIdx {
    if (pageIdx < 0 || pageIdx >= _pageCount) return;
    _drillOpen[pageIdx] = subIdx;
    [self hideAllCardViews];
    if (subIdx >= 0 && subIdx < _drillCount[pageIdx]) {
        _drillScroll[pageIdx][subIdx].hidden = NO;
        _drillScroll[pageIdx][subIdx].contentOffset = CGPointZero;
        _menuLocation.text = [NSString stringWithFormat:@"%@  ·  %@", _pageName[pageIdx], _drillTitle[pageIdx][subIdx]];
    } else {
        _rootScroll[pageIdx].hidden = NO;
        _rootScroll[pageIdx].contentOffset = CGPointZero;
        _menuLocation.text = _pageName[pageIdx];
    }
}

- (void)tabTapped:(UIButton*)sender {
    int p = (int)sender.tag;
    [self showPage:p];
}

- (void)drillTileTapped:(UIButton*)sender {
    int p = (int)(sender.tag / 100);
    int d = (int)(sender.tag % 100);
    if (p != _curPage) [self showPage:p];
    [self drillShow:p index:d];
}

- (void)drillBackTapped:(UIButton*)sender {
    [self drillShow:(int)sender.tag index:-1];
}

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
    if (!self.superview) return;
    CGPoint delta = [gr translationInView:self.superview];
    CGPoint nc = CGPointMake(self.center.x + delta.x, self.center.y + delta.y);
    CGFloat hw = self.bounds.size.width * 0.5;
    CGFloat hh = self.bounds.size.height * 0.5;
    CGRect sb = self.superview.bounds;
    if (sb.size.width > self.bounds.size.width) {
        nc.x = MAX(hw - 40.0, MIN(sb.size.width - hw + 40.0, nc.x));
    }
    if (sb.size.height > self.bounds.size.height) {
        nc.y = MAX(hh, MIN(sb.size.height - hh + 40.0, nc.y));
    }
    self.center = nc;
    [gr setTranslation:CGPointZero inView:self.superview];
}

// =========================================================================
// Actions
// =========================================================================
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
        case 209: s.attackableOnly = on; break;
        case 210: s.cdCountdownNumbers = on; break;
        case 300: s.radarOn = on; break;
        case 301: s.radarTeammates = on; break;
        case 302: s.radarLaneMinions = on; break;
        case 303: s.lordTurtle = on; break;
        case 304: s.jungleCamps = on; break;
        case 305: s.monstersThroughFog = on; break;
        case 306: s.campRespawnTimer = on; break;
        case 307: s.radarFrame = on; break;
        case 320: s.monstersShow = on; break;
        case 321: s.monsterHp = on; break;
        case 322: s.lordAttackWarn = on; break;
        case 323: s.turtleAlert = on; break;
        case 330: s.comboKillCheck = on; break;
        case 331: s.oneHitKill = on; break;
        case 332: s.dangerIcon = on; break;
        case 333: s.gankWarning = on; break;
        case 401: s.predictionReticle = on; break;
        case 500: s.skillshotAimOn = on; break;
        case 501: s.hookRememberDodgers = on; break;
        case 600: s.autoSpell = on; break;
        case 601: s.autoRetrib = on; break;
        case 602: s.retribLord = on; break;
        case 603: s.retribBlueBuff = on; break;
        case 604: s.autoRetreat = on; break;
        case 605: s.autoLane = on; break;
        case 606: s.autoFarm = on; break;
        case 607: s.autoFarmHarvest = on; break;
        case 608: s.retribEnemyNear = on; break;
        case 609: s.retribTurtle = on; break;
        case 611: s.retribRedBuff = on; break;
        case 612: s.retribCreeps = on; break;
        case 613: s.invadeEnemyJungle = on; break;
        case 614: s.secureLastHits = on; break;
        case 615: s.autoFarmReplant = on; break;
        case 800: s.comboEnabled = on; break;
        case 801: s.fastCombo = on; break;
        case 802: s.hardFocus = on; break;
        case 803: s.ultInCombo = on; break;
        case 804: s.ignoreInvisible = on; break;
        case 806: s.spellInCombo = on; break;
        case 808: s.comboAutoFire = on; break;
        case 820: s.relAimS1 = on; break;
        case 821: s.relAimS2 = on; break;
        case 822: s.relAimS3 = on; break;
        case 823: s.relAimS4 = on; break;
        case 824: s.relAimBasic = on; break;
        case 830: s.lingAutoBlade = on; break;
        case 831: s.kimmyAutoBasic = on; break;
        case 832: s.kaditaFlicker = on; break;
        case 833: s.xavierKillSteal = on; break;
        case 834: s.johnsonAutoCar = on; break;
        case 840: s.selenaAbyssalS1 = on; break;
        case 841: s.selenaAbyssalUlt = on; break;
        case 842: s.kimmyAutoFireNearby = on; break;
        case 843: s.lingBladeEsp = on; break;
        case 844: s.johnsonShowRoute = on; break;
        case 900: s.panicItems = on; break;
        case 1000: s.forceHighFps = on; break;
        case 1001: s.showFpsCounter = on; break;
        case 1003:
            s.streamerMode = on;
            [[NSNotificationCenter defaultCenter] postNotificationName:@"PoseidonCaptureSettingChanged" object:nil];
            break;
        case 1004:
            s.hideFromCapture = on;
            [[NSNotificationCenter defaultCenter] postNotificationName:@"PoseidonCaptureSettingChanged" object:nil];
            break;
        case 1006: s.lightRepaint = on; break;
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

- (void)cdModeChanged:(UISegmentedControl*)seg {
    Poseidon::Settings& s = Poseidon::Settings::Shared();
    s.cdMode = (seg.selectedSegmentIndex == 1)
        ? Poseidon::CooldownStyle::TextOnly
        : Poseidon::CooldownStyle::IconRing;
    s.SaveDefaults();
}

- (void)boxStyleChanged:(UISegmentedControl*)seg {
    Poseidon::Settings& s = Poseidon::Settings::Shared();
    s.enemyBoxStyle = (int)seg.selectedSegmentIndex;
    _boxPreview.style = s.enemyBoxStyle;
    [_boxPreview setNeedsDisplay];
    s.SaveDefaults();
}

- (void)hpStyleChanged:(UISegmentedControl*)seg {
    Poseidon::Settings& s = Poseidon::Settings::Shared();
    s.hpBarStyle = (int)seg.selectedSegmentIndex;
    _hpPreview.style = s.hpBarStyle;
    [_hpPreview setNeedsDisplay];
    s.SaveDefaults();
}

- (void)nameFontChanged:(UISegmentedControl*)seg {
    Poseidon::Settings& s = Poseidon::Settings::Shared();
    s.nameFontStyle = (int)seg.selectedSegmentIndex;
    _namePreview.style = s.nameFontStyle;
    [_namePreview setNeedsDisplay];
    s.SaveDefaults();
}

- (void)monBoxStyleChanged:(UISegmentedControl*)seg {
    Poseidon::Settings& s = Poseidon::Settings::Shared();
    s.monBoxStyle = (int)seg.selectedSegmentIndex;
    _monBoxPreview.style = s.monBoxStyle;
    [_monBoxPreview setNeedsDisplay];
    s.SaveDefaults();
}

- (void)monHpStyleChanged:(UISegmentedControl*)seg {
    Poseidon::Settings& s = Poseidon::Settings::Shared();
    s.monHpStyle = (int)seg.selectedSegmentIndex;
    _monHpPreview.style = s.monHpStyle;
    [_monHpPreview setNeedsDisplay];
    s.SaveDefaults();
}

- (void)comboLockModeChanged:(UISegmentedControl*)seg {
    Poseidon::Settings& s = Poseidon::Settings::Shared();
    s.comboLockChoice = (int)seg.selectedSegmentIndex;
    s.SaveDefaults(s.currentHeroId);
}

- (void)updateLblForSlider:(UISlider*)sl prefix:(NSString*)pfx fmt:(NSString*)fmt {
    UILabel* lbl = (UILabel*)[sl.superview viewWithTag:sl.tag + 5000];
    if (lbl) lbl.text = [NSString stringWithFormat:@"%@: %@", pfx, [NSString stringWithFormat:fmt, sl.value]];
}

- (void)boxThickChanged:(UISlider*)sl {
    Poseidon::Settings::Shared().boxThickness = sl.value;
    _boxPreview.lineW = sl.value;
    [_boxPreview setNeedsDisplay];
    _monBoxPreview.lineW = sl.value;
    [_monBoxPreview setNeedsDisplay];
    [self updateLblForSlider:sl prefix:@"Box thickness" fmt:@"%.1f pt"];
}
- (void)hpBarHChanged:(UISlider*)sl {
    Poseidon::Settings::Shared().hpBarH = sl.value;
    [_hpPreview setNeedsDisplay];
    [_monHpPreview setNeedsDisplay];
    [self updateLblForSlider:sl prefix:@"Bar thickness" fmt:@"%.1f pt"];
}
- (void)hpBarWChanged:(UISlider*)sl {
    Poseidon::Settings::Shared().hpBarW = sl.value;
    [_hpPreview setNeedsDisplay];
    [_monHpPreview setNeedsDisplay];
    [self updateLblForSlider:sl prefix:@"Bar width" fmt:@"%.0f%%"];
}
- (void)nameSizeChanged:(UISlider*)sl {
    Poseidon::Settings::Shared().nameFont = sl.value;
    Poseidon::Settings::Shared().nameSize = sl.value;
    [_namePreview setNeedsDisplay];
    [self updateLblForSlider:sl prefix:@"Text size" fmt:@"%.0f pt"];
}
- (void)nameOutlineChanged:(UISlider*)sl {
    Poseidon::Settings::Shared().nameOutline = sl.value;
    [_namePreview setNeedsDisplay];
    [self updateLblForSlider:sl prefix:@"Outline thickness" fmt:@"%.1f"];
}
- (void)clRowXChanged:(UISlider*)sl { Poseidon::Settings::Shared().comboRowX = sl.value; [self updateLblForSlider:sl prefix:@"Row X" fmt:@"%.0f"]; }
- (void)clRowYChanged:(UISlider*)sl { Poseidon::Settings::Shared().comboRowY = sl.value; [self updateLblForSlider:sl prefix:@"Row Y" fmt:@"%.0f"]; }
- (void)cdListSizeChanged:(UISlider*)sl { Poseidon::Settings::Shared().cdRowSize = sl.value; [self updateLblForSlider:sl prefix:@"Cooldown row size" fmt:@"%.1f pt"]; }
- (void)droneZoom:(UISlider*)sl { Poseidon::Settings::Shared().droneZoom = sl.value; [self updateLblForSlider:sl prefix:@"Zoom out" fmt:@"%.2fx"]; }
- (void)heroIconSizeChanged:(UISlider*)sl { Poseidon::Settings::Shared().heroIconSize = sl.value; [self updateLblForSlider:sl prefix:@"Portrait size" fmt:@"%.0f%%"]; }
- (void)aimbotSpeed:(UISlider*)sl { Poseidon::Settings::Shared().aimSpeed = sl.value; [self updateLblForSlider:sl prefix:@"Aim speed" fmt:@"%.0f"]; }
- (void)aimbotDistance:(UISlider*)sl { Poseidon::Settings::Shared().aimDistance = sl.value; [self updateLblForSlider:sl prefix:@"Distance" fmt:@"%.0f"]; }
- (void)aimLeadMulChanged:(UISlider*)sl { Poseidon::Settings::Shared().aimLeadMul = sl.value; [self updateLblForSlider:sl prefix:@"Lead multiplier" fmt:@"%.2fx"]; }
- (void)hookRangeChanged:(UISlider*)sl { Poseidon::Settings::Shared().hookRange = sl.value; [self updateLblForSlider:sl prefix:@"Range" fmt:@"%.0f"]; }
- (void)hookSpeedChanged:(UISlider*)sl { Poseidon::Settings::Shared().hookSpeed = sl.value; [self updateLblForSlider:sl prefix:@"Projectile speed" fmt:@"%.0f"]; }
- (void)aspellHpChanged:(UISlider*)sl { Poseidon::Settings::Shared().aspellHpPct = sl.value; [self updateLblForSlider:sl prefix:@"Cast below" fmt:@"%.0f%% HP"]; }
- (void)retreatHpChanged:(UISlider*)sl { Poseidon::Settings::Shared().retreatHpPct = sl.value; [self updateLblForSlider:sl prefix:@"Retreat below" fmt:@"%.0f%% HP"]; }
- (void)retribMarginChanged:(UISlider*)sl { Poseidon::Settings::Shared().retribMargin = sl.value; [self updateLblForSlider:sl prefix:@"Lethal margin" fmt:@"%.2f"]; }
- (void)retribEnemyRangeChanged:(UISlider*)sl { Poseidon::Settings::Shared().retribEnemyRange = sl.value; [self updateLblForSlider:sl prefix:@"Enemy range" fmt:@"%.0f"]; }
- (void)retribRangeChanged:(UISlider*)sl { Poseidon::Settings::Shared().retribCastRange = sl.value; [self updateLblForSlider:sl prefix:@"Cast range" fmt:@"%.1f"]; }
- (void)comboGapMulChanged:(UISlider*)sl { Poseidon::Settings::Shared().comboGapMul = sl.value; [self updateLblForSlider:sl prefix:@"Combo delay" fmt:@"%.2fx"]; }
- (void)comboSizeChanged:(UISlider*)sl { Poseidon::Settings::Shared().comboSize = sl.value; [self updateLblForSlider:sl prefix:@"Button size" fmt:@"%.0f"]; }
- (void)relAimRangeChanged:(UISlider*)sl { Poseidon::Settings::Shared().relAimRange = sl.value; [self updateLblForSlider:sl prefix:@"Redirect range" fmt:@"%.0f"]; }
- (void)panicHpChanged:(UISlider*)sl { Poseidon::Settings::Shared().panicHpPct = sl.value; [self updateLblForSlider:sl prefix:@"Trigger at HP" fmt:@"%.0f%%"]; }
- (void)fnReachChanged:(UISlider*)sl { Poseidon::Settings::Shared().fnReach = sl.value; [self updateLblForSlider:sl prefix:@"Cable reach" fmt:@"%.1f"]; }
- (void)lagDurationChanged:(UISlider*)sl { Poseidon::Settings::Shared().lagDuration = sl.value; [self updateLblForSlider:sl prefix:@"Duration (seconds)" fmt:@"%.1f"]; }

- (void)refreshSwatchSlot:(int)slot selected:(int)sel {
    if (slot < 0 || slot >= 5 || !_swatchRows[slot]) return;
    for (int i = 0; i < (int)_swatchRows[slot].count; ++i) {
        UIButton* b = _swatchRows[slot][i];
        b.layer.borderWidth = (i == sel) ? 2.2 : 0.8;
        b.layer.borderColor = (i == sel) ? PGold(1.0).CGColor : [UIColor colorWithWhite:1 alpha:0.28].CGColor;
    }
}

- (void)enemyColorTapped:(UIButton*)b {
    int idx = (b.tag >= 290) ? (int)(b.tag - 290) : (int)(b.tag - 250);
    Poseidon::Settings::Shared().enemyColorIdx = idx;
    _boxPreview.colorA = idx; [_boxPreview setNeedsDisplay];
    _namePreview.colorA = idx; [_namePreview setNeedsDisplay];
    [self refreshSwatchSlot:0 selected:idx];
    [self refreshSwatchSlot:4 selected:idx];
}

- (void)allyColorTapped:(UIButton*)b {
    int idx = (b.tag >= 295) ? (int)(b.tag - 295) : (int)(b.tag - 260);
    Poseidon::Settings::Shared().allyColorIdx = idx;
    _boxPreview.colorB = idx; [_boxPreview setNeedsDisplay];
    _namePreview.colorB = idx; [_namePreview setNeedsDisplay];
    [self refreshSwatchSlot:1 selected:idx];
}

- (void)monBossColorTapped:(UIButton*)b {
    int idx = (int)(b.tag - 270);
    Poseidon::Settings::Shared().monBossColorIdx = idx;
    _monBoxPreview.colorA = idx; [_monBoxPreview setNeedsDisplay];
    _monHpPreview.colorA = idx; [_monHpPreview setNeedsDisplay];
    [self refreshSwatchSlot:2 selected:idx];
}

- (void)monCampColorTapped:(UIButton*)b {
    int idx = (int)(b.tag - 280);
    Poseidon::Settings::Shared().monCampColorIdx = idx;
    _monBoxPreview.colorB = idx; [_monBoxPreview setNeedsDisplay];
    _monHpPreview.colorB = idx; [_monHpPreview setNeedsDisplay];
    [self refreshSwatchSlot:3 selected:idx];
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

// --- Heroes Roster & Detail Navigation ---
- (void)heroSearchChanged:(UITextField*)tf {
    NSString* q = tf.text.lowercaseString;
    CGFloat innerW = _card.bounds.size.width - 44.0;
    int cols = MAX(4, (int)(innerW / 76.0));
    CGFloat slotW = innerW / (CGFloat)cols;
    CGFloat tileSz = 54.0;
    int vis = 0;
    for (int i = 0; i < (int)_heroGridButtons.count; ++i) {
        UIButton* hb = _heroGridButtons[i];
        UILabel* hl = _heroGridLabels[i];
        NSString* title = hb.accessibilityLabel.lowercaseString;
        BOOL hide = (q.length > 0 && ![title containsString:q]);
        hb.hidden = hide;
        hl.hidden = hide;
        if (!hide) {
            int col = vis % cols;
            int row = vis / cols;
            CGFloat cx = 10.0 + col * slotW + (slotW - tileSz) * 0.5;
            CGFloat cy = _heroGridStartY + row * 76.0;
            hb.frame = CGRectMake(cx, cy, tileSz, tileSz);
            hl.frame = CGRectMake(10.0 + col * slotW, cy + tileSz + 2.0, slotW, 14.0);
            ++vis;
        }
    }
    _heroNoResults.hidden = (vis > 0);
    int rows = MAX(1, (vis + cols - 1) / cols);
    CGFloat boxH = _heroGridStartY + rows * 76.0 + 10.0;
    CGRect bf = _heroRosterBox.frame;
    bf.size.height = boxH;
    _heroRosterBox.frame = bf;
    CGFloat contentH = MAX(CGRectGetMaxY(_heroRosterBox.frame) + 14.0, _heroRoster.bounds.size.height);
    _rootContent[3].frame = CGRectMake(0, 0, _card.bounds.size.width, contentH);
    _heroRoster.contentSize = CGSizeMake(_card.bounds.size.width, contentH);
}

- (void)syncHeroChips {
    Poseidon::Settings& s = Poseidon::Settings::Shared();
    [_chipByTag[@(800)] setOn:s.comboEnabled animated:NO];
    [_chipByTag[@(801)] setOn:s.fastCombo animated:NO];
    [_chipByTag[@(802)] setOn:s.hardFocus animated:NO];
    [_chipByTag[@(803)] setOn:s.ultInCombo animated:NO];
    [_chipByTag[@(804)] setOn:s.ignoreInvisible animated:NO];
    [_chipByTag[@(805)] setOn:s.comboArrange animated:NO];
    [_chipByTag[@(806)] setOn:s.spellInCombo animated:NO];
    [_chipByTag[@(808)] setOn:s.comboAutoFire animated:NO];
    [_chipByTag[@(820)] setOn:s.relAimS1 animated:NO];
    [_chipByTag[@(821)] setOn:s.relAimS2 animated:NO];
    [_chipByTag[@(822)] setOn:s.relAimS3 animated:NO];
    [_chipByTag[@(823)] setOn:s.relAimS4 animated:NO];
    [_chipByTag[@(824)] setOn:s.relAimBasic animated:NO];
    [_chipByTag[@(1100)] setOn:s.crFabOn animated:NO];
    [_chipByTag[@(830)] setOn:s.lingAutoBlade animated:NO];
    [_chipByTag[@(831)] setOn:s.kimmyAutoBasic animated:NO];
    [_chipByTag[@(832)] setOn:s.kaditaFlicker animated:NO];
    [_chipByTag[@(833)] setOn:s.xavierKillSteal animated:NO];
    [_chipByTag[@(834)] setOn:s.johnsonAutoCar animated:NO];
    [_chipByTag[@(840)] setOn:s.selenaAbyssalS1 animated:NO];
    [_chipByTag[@(841)] setOn:s.selenaAbyssalUlt animated:NO];
    [_chipByTag[@(842)] setOn:s.kimmyAutoFireNearby animated:NO];
    [_chipByTag[@(843)] setOn:s.lingBladeEsp animated:NO];
    [_chipByTag[@(844)] setOn:s.johnsonShowRoute animated:NO];
}

- (void)heroPickTapped:(UIButton*)b {
    [_heroSearch resignFirstResponder];
    Poseidon::Settings& s = Poseidon::Settings::Shared();
    s.currentHeroId = (int)b.tag;
    s.LoadDefaults(s.currentHeroId);
    [self syncHeroChips];

    NSString* hName = b.accessibilityLabel.length ? b.accessibilityLabel : [NSString stringWithFormat:@"Hero %d", s.currentHeroId];
    _heroSelBadge.image = PoseidonHeroPortrait(s.currentHeroId, hName);
    _heroSelNameLbl.text = hName;
    _heroComboLbl.text = [NSString stringWithFormat:@"Combo: %s",
                          Poseidon::Features::ComboDescriptionForHero(s.currentHeroId)];
    [self relayoutHeroSectionTilesForHero:s.currentHeroId];
    [self hideAllCardViews];
    _heroDetail.hidden = NO;
    _heroDetail.contentOffset = CGPointZero;
    [self heroShowSection:-1];
    _menuLocation.text = [NSString stringWithFormat:@"HEROES  ·  %@", hName];
}

- (void)heroBackTapped:(UIButton*)b {
    [self hideAllCardViews];
    _heroRoster.hidden = NO;
    _menuLocation.text = @"HEROES";
}

- (void)heroSecTileTapped:(UIButton*)b {
    [self heroShowSection:(int)b.tag];
}

- (void)heroSectionBackTapped:(UIButton*)b {
    [self heroShowSection:-1];
}

- (void)heroShowSection:(int)secIdx {
    _heroSecMenu.hidden = (secIdx >= 0);
    for (int i = 0; i < _heroSecCount; ++i) {
        _heroSecBox[i].hidden = (i != secIdx);
    }
    CGFloat maxH = (secIdx >= 0 && secIdx < _heroSecCount)
        ? CGRectGetMaxY(_heroSecBox[secIdx].frame) + 12.0
        : CGRectGetMaxY(_heroSecMenu.frame) + 12.0;
    CGFloat h = MAX(maxH, _heroDetail.bounds.size.height);
    _heroDetailContent.frame = CGRectMake(0, 0, _card.bounds.size.width, h);
    _heroDetail.contentSize = CGSizeMake(_card.bounds.size.width, h);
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
    const char* langs[] = {
        "Menu language: English",
        "Menu language: Bahasa Indonesia",
        "Menu language: Türkçe",
        "Menu language: ភាសាខ្មែរ"
    };
    [b setTitle:[NSString stringWithUTF8String:langs[(int)s.language]] forState:UIControlStateNormal];
}

- (void)wipeAccountTapped:(UIButton*)b { Poseidon::Features::TriggerAccountWipe(); }
- (void)aboutBuildTapped:(UIButton*)b {}

- (BOOL)textFieldShouldReturn:(UITextField*)tf {
    [tf resignFirstResponder];
    return YES;
}

@end
