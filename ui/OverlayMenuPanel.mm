#import "OverlayMenuPanel.h"
#import "OverlayControls.h"
#import "OverlayWindow.h"
#import "PoseidonConfig.h"
#import "ZSkinBrowser.h"
#import "GameFeatures.h"
#import <QuartzCore/QuartzCore.h>

namespace Poseidon { namespace AntiCheat { NSArray<NSString*>* TerminalLogs(); } }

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
    NSMutableArray<UIButton*>* _tabButtons;

    // Header & status badges
    UIView* _logoBadge;
    CALayer* _logoHalo;
    UILabel* _headerStatus;
    UILabel* _fpsReadout;

    // Hero roster search/profile controls
    UITextField* _heroSearch;
    UILabel* _heroComboLbl;
    UIButton* _heroSelectedBtn;
    NSMutableArray<UIButton*>* _heroGridButtons;

    // Live style preview
    ZBoxPreview* _boxPreview;
    UILabel* _terminalLbl;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        _pageCount = 0;
        _curPage = 0;
        _tabButtons = [NSMutableArray array];
        _heroGridButtons = [NSMutableArray array];

        self.backgroundColor = [UIColor clearColor];
        self.layer.cornerRadius = 16.0;
        self.clipsToBounds = NO;

        UIBlurEffect* blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark];
        _backdrop = [[UIVisualEffectView alloc] initWithEffect:blur];
        _backdrop.frame = self.bounds;
        _backdrop.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _backdrop.layer.cornerRadius = 16.0;
        _backdrop.clipsToBounds = YES;
        [self addSubview:_backdrop];

        _backTint = [[UIView alloc] initWithFrame:self.bounds];
        _backTint.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _backTint.backgroundColor = [UIColor colorWithRed:0.04 green:0.05 blue:0.09 alpha:0.86];
        _backTint.layer.cornerRadius = 16.0;
        _backTint.clipsToBounds = YES;
        [self addSubview:_backTint];

        _neonBorder = [[ZNeonFrameView alloc] initWithFrame:self.bounds];
        _neonBorder.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [self addSubview:_neonBorder];

        _newYearArt = [[ZNewYearArt alloc] initWithFrame:CGRectMake(0, 0, frame.size.width, 64)];
        _newYearArt.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        [_backTint addSubview:_newYearArt];

        [self buildHeader:CGRectMake(0, 0, frame.size.width, 52)];

        CGFloat sideW = 114.0;
        _tabSidebar = [[UIScrollView alloc] initWithFrame:CGRectMake(8, 56, sideW, frame.size.height - 64)];
        _tabSidebar.autoresizingMask = UIViewAutoresizingFlexibleHeight;
        _tabSidebar.showsVerticalScrollIndicator = NO;
        [_backTint addSubview:_tabSidebar];

        _tabIndicator = [[UIView alloc] initWithFrame:CGRectMake(0, 4, 3, 24)];
        _tabIndicator.backgroundColor = [UIColor colorWithRed:0.18 green:0.86 blue:1.0 alpha:1.0];
        _tabIndicator.layer.cornerRadius = 1.5;
        [_tabSidebar addSubview:_tabIndicator];

        _card = [[UIView alloc] initWithFrame:CGRectMake(sideW + 14, 56, frame.size.width - sideW - 22, frame.size.height - 64)];
        _card.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _card.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.03];
        _card.layer.cornerRadius = 12.0;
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
    _logoBadge = [[UIView alloc] initWithFrame:CGRectMake(14, 12, 28, 28)];
    _logoBadge.layer.cornerRadius = 8.0;
    _logoBadge.backgroundColor = [UIColor colorWithRed:0.15 green:0.82 blue:1.0 alpha:0.20];
    [_backTint addSubview:_logoBadge];

    UILabel* zMark = [[UILabel alloc] initWithFrame:_logoBadge.bounds];
    zMark.text = @"Z";
    zMark.textAlignment = NSTextAlignmentCenter;
    zMark.font = [UIFont boldSystemFontOfSize:15.0];
    zMark.textColor = [UIColor colorWithRed:0.22 green:0.88 blue:1.0 alpha:1.0];
    [_logoBadge addSubview:zMark];

    UILabel* brand = [[UILabel alloc] initWithFrame:CGRectMake(50, 9, 170, 20)];
    brand.text = @"0xPOSEIDON";
    brand.font = [UIFont boldSystemFontOfSize:15.0];
    brand.textColor = [UIColor whiteColor];
    [_backTint addSubview:brand];

    _menuLocation = [[UILabel alloc] initWithFrame:CGRectMake(50, 28, 200, 14)];
    _menuLocation.text = @"HOME";
    _menuLocation.font = [UIFont systemFontOfSize:10.5 weight:UIFontWeightMedium];
    _menuLocation.textColor = [UIColor colorWithRed:0.55 green:0.75 blue:0.92 alpha:1.0];
    [_backTint addSubview:_menuLocation];

    _headerStatus = [[UILabel alloc] initWithFrame:CGRectMake(rect.size.width - 230, 16, 170, 18)];
    _headerStatus.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    _headerStatus.text = @"FULL  |  999d left  |  v1 ok";
    _headerStatus.textAlignment = NSTextAlignmentRight;
    _headerStatus.font = [UIFont monospacedSystemFontOfSize:10.5 weight:UIFontWeightMedium];
    _headerStatus.textColor = [UIColor colorWithRed:0.30 green:0.94 blue:0.58 alpha:1.0];
    [_backTint addSubview:_headerStatus];

    UIButton* closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    closeBtn.frame = CGRectMake(rect.size.width - 48, 12, 34, 28);
    closeBtn.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    [closeBtn setTitle:@"✕" forState:UIControlStateNormal];
    [closeBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    closeBtn.titleLabel.font = [UIFont boldSystemFontOfSize:14.0];
    [closeBtn addTarget:self action:@selector(closeMenu) forControlEvents:UIControlEventTouchUpInside];
    [_backTint addSubview:closeBtn];
}

- (int)beginPageNamed:(const char*)name title:(NSString*)title subtitle:(NSString*)subtitle {
    if (_pageCount >= 13) return _pageCount - 1;
    int idx = _pageCount++;
    _pageName[idx] = [NSString stringWithUTF8String:name];

    UIScrollView* sv = [[UIScrollView alloc] initWithFrame:_card.bounds];
    sv.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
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
    CGFloat h = MAX(_pageH[idx] + 16.0, sv.bounds.size.height);
    content.frame = CGRectMake(0, 0, _card.bounds.size.width, h);
    sv.contentSize = CGSizeMake(_card.bounds.size.width, h);
}

- (CGFloat)addPageHero:(NSString*)title subtitle:(NSString*)sub on:(UIView*)parent at:(CGFloat)y width:(CGFloat)w {
    UILabel* t = [[UILabel alloc] initWithFrame:CGRectMake(14, y, w - 28, 22)];
    t.text = title;
    t.font = [UIFont boldSystemFontOfSize:16.0];
    t.textColor = [UIColor whiteColor];
    [parent addSubview:t];

    UILabel* s = [[UILabel alloc] initWithFrame:CGRectMake(14, y + 21, w - 28, 16)];
    s.text = sub;
    s.font = [UIFont systemFontOfSize:11.0];
    s.textColor = [UIColor colorWithWhite:0.68 alpha:1.0];
    [parent addSubview:s];
    return y + 44.0;
}

- (CGFloat)addSectionHeader:(NSString*)hdr on:(UIView*)parent at:(CGFloat)y width:(CGFloat)w {
    UILabel* l = [[UILabel alloc] initWithFrame:CGRectMake(14, y + 4, w - 28, 16)];
    l.text = hdr.uppercaseString;
    l.font = [UIFont boldSystemFontOfSize:10.0];
    l.textColor = [UIColor colorWithRed:0.25 green:0.86 blue:1.0 alpha:0.90];
    [parent addSubview:l];
    return y + 24.0;
}

- (CGFloat)addChip:(NSString*)title on:(BOOL)on tag:(NSInteger)tag action:(SEL)sel onView:(UIView*)parent at:(CGFloat)y width:(CGFloat)w {
    ZChip* chip = [[ZChip alloc] initWithFrame:CGRectMake(14, y, w - 28, 36)];
    chip.tag = tag;
    [chip setTitle:title];
    [chip setOn:on animated:NO];
    [chip addTarget:self action:sel forControlEvents:UIControlEventValueChanged];
    [parent addSubview:chip];
    return y + 42.0;
}

- (CGFloat)addSlider:(NSString*)title value:(float)val min:(float)mn max:(float)mx fmt:(NSString*)fmt tag:(NSInteger)tag action:(SEL)sel onView:(UIView*)parent at:(CGFloat)y width:(CGFloat)w {
    UILabel* lbl = [[UILabel alloc] initWithFrame:CGRectMake(14, y, w - 28, 18)];
    lbl.tag = tag + 5000;
    lbl.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightMedium];
    lbl.textColor = [UIColor colorWithWhite:0.90 alpha:1.0];
    lbl.text = [NSString stringWithFormat:@"%@: %@", title, [NSString stringWithFormat:fmt, val]];
    [parent addSubview:lbl];

    UISlider* sl = [[UISlider alloc] initWithFrame:CGRectMake(14, y + 18, w - 28, 26)];
    sl.minimumValue = mn;
    sl.maximumValue = mx;
    sl.value = val;
    sl.tag = tag;
    sl.minimumTrackTintColor = [UIColor colorWithRed:0.20 green:0.85 blue:1.0 alpha:1.0];
    [sl addTarget:self action:sel forControlEvents:UIControlEventValueChanged];
    [parent addSubview:sl];
    return y + 48.0;
}

- (CGFloat)addActionButton:(NSString*)title filled:(BOOL)filled tag:(NSInteger)tag action:(SEL)sel onView:(UIView*)parent at:(CGFloat)y width:(CGFloat)w {
    UIButton* btn = [UIButton buttonWithType:UIButtonTypeSystem];
    btn.frame = CGRectMake(14, y, w - 28, 34);
    btn.tag = tag;
    btn.layer.cornerRadius = 9.0;
    btn.titleLabel.font = [UIFont boldSystemFontOfSize:12.0];
    [btn setTitle:title forState:UIControlStateNormal];
    if (filled) {
        btn.backgroundColor = [UIColor colorWithRed:0.16 green:0.78 blue:1.0 alpha:0.25];
        btn.layer.borderWidth = 1.0;
        btn.layer.borderColor = [UIColor colorWithRed:0.20 green:0.86 blue:1.0 alpha:0.75].CGColor;
        [btn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    } else {
        btn.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.07];
        [btn setTitleColor:[UIColor colorWithWhite:0.90 alpha:1.0] forState:UIControlStateNormal];
    }
    [btn addTarget:self action:sel forControlEvents:UIControlEventTouchUpInside];
    [parent addSubview:btn];
    return y + 40.0;
}

- (CGFloat)addSwatches:(int)selected tagBase:(NSInteger)tagBase action:(SEL)sel onView:(UIView*)parent at:(CGFloat)y width:(CGFloat)w {
    NSArray<UIColor*>* pal = Poseidon::Settings::SwatchPalette();
    CGFloat sz = 24.0;
    CGFloat gap = 8.0;
    for (int i = 0; i < (int)pal.count; ++i) {
        UIButton* b = [UIButton buttonWithType:UIButtonTypeCustom];
        b.frame = CGRectMake(14 + i * (sz + gap), y, sz, sz);
        b.backgroundColor = pal[i];
        b.layer.cornerRadius = sz * 0.5;
        b.layer.borderWidth = (i == selected) ? 2.5 : 0.8;
        b.layer.borderColor = (i == selected) ? UIColor.whiteColor.CGColor : [UIColor colorWithWhite:1 alpha:0.3].CGColor;
        b.tag = tagBase + i;
        [b addTarget:self action:sel forControlEvents:UIControlEventTouchUpInside];
        [parent addSubview:b];
    }
    return y + 32.0;
}

- (void)buildAllPages {
    Poseidon::Settings& s = Poseidon::Settings::Shared();
    CGFloat w = _card.bounds.size.width;

    // 0: HOME
    int pHome = [self beginPageNamed:"HOME" title:@"Quick access" subtitle:@"Menu and device settings"];
    CGFloat y = _pageH[pHome];
    y = [self addChip:@"ESP Master" on:s.espMaster tag:100 action:@selector(switchChanged:) onView:_pageView[pHome] at:y width:w];
    y = [self addChip:@"Drone view" on:s.droneView tag:101 action:@selector(droneToggled:) onView:_pageView[pHome] at:y width:w];
    y = [self addChip:@"Skill cooldowns" on:s.skillCooldowns tag:102 action:@selector(switchChanged:) onView:_pageView[pHome] at:y width:w];
    y = [self addActionButton:@"TERMINAL - bypass log" filled:YES tag:103 action:@selector(terminalTapped:) onView:_pageView[pHome] at:y width:w];
    y = [self addActionButton:@"Close menu" filled:NO tag:104 action:@selector(closeMenu) onView:_pageView[pHome] at:y width:w];
    _terminalLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, y, w - 28, 90)];
    _terminalLbl.numberOfLines = 0;
    _terminalLbl.font = [UIFont monospacedSystemFontOfSize:9.5 weight:UIFontWeightRegular];
    _terminalLbl.textColor = [UIColor colorWithRed:0.48 green:0.95 blue:0.70 alpha:1.0];
    _terminalLbl.text = [[Poseidon::AntiCheat::TerminalLogs() valueForKey:@"description"] componentsJoinedByString:@"\n"];
    [_pageView[pHome] addSubview:_terminalLbl];
    y += 96.0;
    _pageH[pHome] = y; [self finishPage:pHome];

    // 1: VISION
    int pVis = [self beginPageNamed:"VISION" title:@"Vision" subtitle:@"what you see in the match"];
    y = _pageH[pVis];
    y = [self addSectionHeader:@"esp features" on:_pageView[pVis] at:y width:w];
    y = [self addChip:@"Enemy boxes" on:s.enemyBoxes tag:200 action:@selector(switchChanged:) onView:_pageView[pVis] at:y width:w];
    y = [self addChip:@"Hero names" on:s.heroNames tag:201 action:@selector(switchChanged:) onView:_pageView[pVis] at:y width:w];
    y = [self addChip:@"HP bars" on:s.hpBars tag:202 action:@selector(switchChanged:) onView:_pageView[pVis] at:y width:w];
    y = [self addChip:@"Distance" on:s.distanceText tag:203 action:@selector(switchChanged:) onView:_pageView[pVis] at:y width:w];
    y = [self addChip:@"ESP lines" on:s.espLines tag:204 action:@selector(switchChanged:) onView:_pageView[pVis] at:y width:w];
    y = [self addChip:@"Wall rays 6m" on:s.wallRays6m tag:205 action:@selector(switchChanged:) onView:_pageView[pVis] at:y width:w];
    y = [self addChip:@"Wall map (full)" on:s.wallMapFull tag:206 action:@selector(switchChanged:) onView:_pageView[pVis] at:y width:w];
    y = [self addChip:@"Nana passive" on:s.nanaPassive tag:207 action:@selector(switchChanged:) onView:_pageView[pVis] at:y width:w];
    y = [self addChip:@"Teammate boxes" on:s.teammateBoxes tag:208 action:@selector(switchChanged:) onView:_pageView[pVis] at:y width:w];
    y = [self addSectionHeader:@"esp style" on:_pageView[pVis] at:y width:w];
    _boxPreview = [[ZBoxPreview alloc] initWithFrame:CGRectMake(14, y, w - 28, 58)];
    [_pageView[pVis] addSubview:_boxPreview];
    y += 64.0;
    y = [self addSlider:@"Box thickness" value:s.boxThickness min:0.5f max:5.0f fmt:@"%.1f pt" tag:220 action:@selector(boxThickChanged:) onView:_pageView[pVis] at:y width:w];
    y = [self addSlider:@"Zoom out" value:s.droneZoom min:1.0f max:2.2f fmt:@"%.2fx" tag:221 action:@selector(droneZoom:) onView:_pageView[pVis] at:y width:w];
    y = [self addSwatches:s.enemyColorIdx tagBase:250 action:@selector(enemyColorTapped:) onView:_pageView[pVis] at:y width:w];
    _pageH[pVis] = y; [self finishPage:pVis];

    // 2: MAP
    int pMap = [self beginPageNamed:"MAP" title:@"Radar & Monsters" subtitle:@"Lord, Turtle and camps"];
    y = _pageH[pMap];
    y = [self addChip:@"Radar" on:s.radarOn tag:300 action:@selector(switchChanged:) onView:_pageView[pMap] at:y width:w];
    y = [self addChip:@"Show teammates" on:s.radarTeammates tag:301 action:@selector(switchChanged:) onView:_pageView[pMap] at:y width:w];
    y = [self addChip:@"Lane minions" on:s.radarLaneMinions tag:302 action:@selector(switchChanged:) onView:_pageView[pMap] at:y width:w];
    y = [self addChip:@"Lord and Turtle" on:s.lordTurtle tag:303 action:@selector(switchChanged:) onView:_pageView[pMap] at:y width:w];
    y = [self addChip:@"Jungle camps" on:s.jungleCamps tag:304 action:@selector(switchChanged:) onView:_pageView[pMap] at:y width:w];
    y = [self addChip:@"Through fog" on:s.monstersThroughFog tag:305 action:@selector(switchChanged:) onView:_pageView[pMap] at:y width:w];
    y = [self addChip:@"Camp respawn timer" on:s.campRespawnTimer tag:306 action:@selector(switchChanged:) onView:_pageView[pMap] at:y width:w];
    y = [self addActionButton:@"Radar side: auto" filled:NO tag:310 action:@selector(radarFlipTapped:) onView:_pageView[pMap] at:y width:w];
    _pageH[pMap] = y; [self finishPage:pMap];

    // 3: AIM
    int pAim = [self beginPageNamed:"AIM" title:@"Aim help" subtitle:@"target selection and lead"];
    y = _pageH[pAim];
    y = [self addChip:@"Aimbot" on:s.aimbotOn tag:400 action:@selector(aimbotToggle:) onView:_pageView[pAim] at:y width:w];
    y = [self addChip:@"Prediction reticle" on:s.predictionReticle tag:401 action:@selector(switchChanged:) onView:_pageView[pAim] at:y width:w];
    y = [self addActionButton:[NSString stringWithFormat:@"Target: %s", Poseidon::PriorityTitle(s.aimPriority)]
                       filled:YES tag:402 action:@selector(aimbotPriority:) onView:_pageView[pAim] at:y width:w];
    y = [self addSlider:@"Aim speed" value:s.aimSpeed min:2.0f max:30.0f fmt:@"%.0f" tag:410 action:@selector(aimbotSpeed:) onView:_pageView[pAim] at:y width:w];
    y = [self addSlider:@"Distance" value:s.aimDistance min:5.0f max:30.0f fmt:@"%.0f" tag:411 action:@selector(aimbotDistance:) onView:_pageView[pAim] at:y width:w];
    y = [self addSlider:@"Lead multiplier" value:s.aimLeadMul min:0.2f max:2.0f fmt:@"%.2fx" tag:412 action:@selector(aimLeadMulChanged:) onView:_pageView[pAim] at:y width:w];
    _pageH[pAim] = y; [self finishPage:pAim];

    // 4: SKILLSHOT
    int pSS = [self beginPageNamed:"SKILLSHOT" title:@"Auto aim" subtitle:@"Franco hook / Selena arrow"];
    y = _pageH[pSS];
    y = [self addChip:@"Skillshot auto aim" on:s.skillshotAimOn tag:500 action:@selector(switchChanged:) onView:_pageView[pSS] at:y width:w];
    y = [self addChip:@"Remember who dodges" on:s.hookRememberDodgers tag:501 action:@selector(switchChanged:) onView:_pageView[pSS] at:y width:w];
    y = [self addSlider:@"Range" value:s.hookRange min:5.0f max:25.0f fmt:@"%.0f" tag:502 action:@selector(hookRangeChanged:) onView:_pageView[pSS] at:y width:w];
    y = [self addSlider:@"Projectile speed" value:s.hookSpeed min:5.0f max:35.0f fmt:@"%.0f" tag:503 action:@selector(hookSpeedChanged:) onView:_pageView[pSS] at:y width:w];
    _pageH[pSS] = y; [self finishPage:pSS];

    // 5: AUTOMATION
    int pAuto = [self beginPageNamed:"AUTOMATION" title:@"Automation" subtitle:@"the mod takes the controls"];
    y = _pageH[pAuto];
    y = [self addChip:@"Auto spell" on:s.autoSpell tag:600 action:@selector(switchChanged:) onView:_pageView[pAuto] at:y width:w];
    y = [self addChip:@"Auto retribution" on:s.autoRetrib tag:601 action:@selector(switchChanged:) onView:_pageView[pAuto] at:y width:w];
    y = [self addChip:@"Lord / Turtle" on:s.retribLord tag:602 action:@selector(switchChanged:) onView:_pageView[pAuto] at:y width:w];
    y = [self addChip:@"Blue / Red buff" on:s.retribBlueBuff tag:603 action:@selector(switchChanged:) onView:_pageView[pAuto] at:y width:w];
    y = [self addChip:@"Auto retreat (Beta)" on:s.autoRetreat tag:604 action:@selector(switchChanged:) onView:_pageView[pAuto] at:y width:w];
    y = [self addChip:@"Auto lane (Beta)" on:s.autoLane tag:605 action:@selector(switchChanged:) onView:_pageView[pAuto] at:y width:w];
    y = [self addChip:@"Auto farm (Beta)" on:s.autoFarm tag:606 action:@selector(switchChanged:) onView:_pageView[pAuto] at:y width:w];
    y = [self addChip:@"0xPOSEIDON Farm (Harvest/Replant)" on:s.autoFarmHarvest tag:607 action:@selector(switchChanged:) onView:_pageView[pAuto] at:y width:w];
    y = [self addSlider:@"Retribution lethal margin" value:s.retribMargin min:0.90f max:1.30f fmt:@"%.2f" tag:610 action:@selector(retribMarginChanged:) onView:_pageView[pAuto] at:y width:w];
    _pageH[pAuto] = y; [self finishPage:pAuto];

    // 6: HEROES
    int pHero = [self beginPageNamed:"HEROES" title:@"Heroes" subtitle:@"combos and tuning for every hero"];
    y = _pageH[pHero];
    _heroSearch = [[UITextField alloc] initWithFrame:CGRectMake(14, y, w - 28, 30)];
    _heroSearch.placeholder = @"Pick a hero...";
    _heroSearch.textColor = [UIColor whiteColor];
    _heroSearch.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.08];
    _heroSearch.layer.cornerRadius = 8.0;
    _heroSearch.font = [UIFont systemFontOfSize:12.0];
    _heroSearch.delegate = self;
    [_heroSearch addTarget:self action:@selector(heroSearchChanged:) forControlEvents:UIControlEventEditingChanged];
    [_pageView[pHero] addSubview:_heroSearch];
    y += 38.0;
    _heroComboLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, y, w - 28, 22)];
    _heroComboLbl.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightSemibold];
    _heroComboLbl.textColor = [UIColor colorWithRed:0.35 green:0.92 blue:1.0 alpha:1.0];
    _heroComboLbl.text = @"Select a hero below";
    [_pageView[pHero] addSubview:_heroComboLbl];
    y += 26.0;
    CGFloat bx = 14.0;
    for (const auto& h : Poseidon::Features::HeroCatalog()) {
        if (bx + 94.0 > w - 14.0) { bx = 14.0; y += 34.0; }
        UIButton* hb = [UIButton buttonWithType:UIButtonTypeSystem];
        hb.frame = CGRectMake(bx, y, 88.0, 28.0);
        hb.tag = h.heroId;
        hb.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.08];
        hb.layer.cornerRadius = 7.0;
        hb.titleLabel.font = [UIFont systemFontOfSize:11.0 weight:UIFontWeightMedium];
        [hb setTitle:[NSString stringWithUTF8String:h.name] forState:UIControlStateNormal];
        [hb setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        [hb addTarget:self action:@selector(heroPickTapped:) forControlEvents:UIControlEventTouchUpInside];
        [_pageView[pHero] addSubview:hb];
        [_heroGridButtons addObject:hb];
        bx += 94.0;
    }
    y += 40.0;
    y = [self addActionButton:@"Save hero profile" filled:YES tag:701 action:@selector(heroProfSaveTapped:) onView:_pageView[pHero] at:y width:w];
    y = [self addActionButton:@"Clear hero profile" filled:NO tag:702 action:@selector(heroProfClearTapped:) onView:_pageView[pHero] at:y width:w];
    _pageH[pHero] = y; [self finishPage:pHero];

    // 7: COMBO
    int pCombo = [self beginPageNamed:"COMBO" title:@"Combo" subtitle:@"combo behaviour and lock mode"];
    y = _pageH[pCombo];
    y = [self addChip:@"Enable combo" on:s.comboEnabled tag:800 action:@selector(switchChanged:) onView:_pageView[pCombo] at:y width:w];
    y = [self addChip:@"Fast combo" on:s.fastCombo tag:801 action:@selector(switchChanged:) onView:_pageView[pCombo] at:y width:w];
    y = [self addChip:@"Hard focus" on:s.hardFocus tag:802 action:@selector(switchChanged:) onView:_pageView[pCombo] at:y width:w];
    y = [self addChip:@"ULT in combo" on:s.ultInCombo tag:803 action:@selector(switchChanged:) onView:_pageView[pCombo] at:y width:w];
    y = [self addChip:@"Ignore invisible" on:s.ignoreInvisible tag:804 action:@selector(switchChanged:) onView:_pageView[pCombo] at:y width:w];
    y = [self addChip:@"Arrange floating button" on:s.comboArrange tag:805 action:@selector(comboArrangeToggle:) onView:_pageView[pCombo] at:y width:w];
    y = [self addSlider:@"Combo delay" value:s.comboGapMul min:0.3f max:2.0f fmt:@"%.2fx" tag:810 action:@selector(comboGapMulChanged:) onView:_pageView[pCombo] at:y width:w];
    y = [self addSlider:@"Button size" value:s.comboSize min:32.0f max:76.0f fmt:@"%.0f" tag:811 action:@selector(comboSizeChanged:) onView:_pageView[pCombo] at:y width:w];
    _pageH[pCombo] = y; [self finishPage:pCombo];

    // 8: ITEMS
    int pItems = [self beginPageNamed:"ITEMS" title:@"Panic items" subtitle:@"Auto sell and buy (Immortality -> Winter -> Rose Gold)"];
    y = _pageH[pItems];
    y = [self addChip:@"Auto sell and buy" on:s.panicItems tag:900 action:@selector(switchChanged:) onView:_pageView[pItems] at:y width:w];
    y = [self addSlider:@"Trigger at HP" value:s.panicHpPct min:5.0f max:60.0f fmt:@"%.0f%%" tag:901 action:@selector(panicHpChanged:) onView:_pageView[pItems] at:y width:w];
    _pageH[pItems] = y; [self finishPage:pItems];

    // 9: SYSTEM
    int pSys = [self beginPageNamed:"SYSTEM" title:@"System" subtitle:@"app, account and device"];
    y = _pageH[pSys];
    y = [self addChip:@"Force high FPS" on:s.forceHighFps tag:1000 action:@selector(switchChanged:) onView:_pageView[pSys] at:y width:w];
    y = [self addChip:@"Show FPS counter" on:s.showFpsCounter tag:1001 action:@selector(switchChanged:) onView:_pageView[pSys] at:y width:w];
    y = [self addActionButton:[NSString stringWithFormat:@"Target: %d FPS", s.fpsTarget] filled:NO tag:1002 action:@selector(fpsTargetTapped:) onView:_pageView[pSys] at:y width:w];
    y = [self addChip:@"Streamer mode" on:s.streamerMode tag:1003 action:@selector(switchChanged:) onView:_pageView[pSys] at:y width:w];
    y = [self addChip:@"Hide from capture" on:s.hideFromCapture tag:1004 action:@selector(switchChanged:) onView:_pageView[pSys] at:y width:w];
    y = [self addChip:@"Enable lag switch" on:s.lagSwitchOn tag:1005 action:@selector(lagSwitchToggled:) onView:_pageView[pSys] at:y width:w];
    y = [self addActionButton:@"Browse skins and images" filled:YES tag:1010 action:@selector(skinCatalogTapped:) onView:_pageView[pSys] at:y width:w];
    y = [self addActionButton:@"Language: English / ID / TR / KM" filled:NO tag:1011 action:@selector(langChanged:) onView:_pageView[pSys] at:y width:w];
    y = [self addActionButton:@"FORCE LOGOUT + WIPE ALL DATA" filled:NO tag:1012 action:@selector(wipeAccountTapped:) onView:_pageView[pSys] at:y width:w];
    _pageH[pSys] = y; [self finishPage:pSys];

    // 10: FANNY
    int pFan = [self beginPageNamed:"FANNY" title:@"Fanny Cable" subtitle:@"wall ray planner and flight recorder"];
    y = _pageH[pFan];
    y = [self addChip:@"Cable FAB" on:s.crFabOn tag:1100 action:@selector(crFabToggle:) onView:_pageView[pFan] at:y width:w];
    y = [self addSlider:@"Cable reach" value:s.fnReach min:5.0f max:18.0f fmt:@"%.1f" tag:1101 action:@selector(fnReachChanged:) onView:_pageView[pFan] at:y width:w];
    y = [self addActionButton:@"Probe walls" filled:YES tag:1102 action:@selector(fnProbeWalls:) onView:_pageView[pFan] at:y width:w];
    _pageH[pFan] = y; [self finishPage:pFan];

    // 11: DRAFT
    int pDraft = [self beginPageNamed:"DRAFT" title:@"Room Info" subtitle:@"Who is picking"];
    y = _pageH[pDraft];
    y = [self addChip:@"Draw on game screen" on:s.draftDrawOnScreen tag:1200 action:@selector(switchChanged:) onView:_pageView[pDraft] at:y width:w];
    _pageH[pDraft] = y; [self finishPage:pDraft];

    // 12: LOBBY
    int pLobby = [self beginPageNamed:"LOBBY" title:@"Lobby & Friends" subtitle:@"utilities outside match"];
    y = _pageH[pLobby];
    y = [self addActionButton:@"0xposeidon v1.0" filled:NO tag:1300 action:@selector(aboutBuildTapped:) onView:_pageView[pLobby] at:y width:w];
    _pageH[pLobby] = y; [self finishPage:pLobby];
}

- (void)layoutSidebarTabs {
    CGFloat y = 6.0;
    for (int i = 0; i < _pageCount; ++i) {
        UIButton* b = [UIButton buttonWithType:UIButtonTypeSystem];
        b.frame = CGRectMake(6, y, _tabSidebar.bounds.size.width - 8, 30);
        b.tag = i;
        b.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        b.titleEdgeInsets = UIEdgeInsetsMake(0, 8, 0, 4);
        b.titleLabel.font = [UIFont boldSystemFontOfSize:10.5];
        [b setTitle:_pageName[i] forState:UIControlStateNormal];
        [b setTitleColor:[UIColor colorWithWhite:0.75 alpha:1.0] forState:UIControlStateNormal];
        [b addTarget:self action:@selector(tabTapped:) forControlEvents:UIControlEventTouchUpInside];
        [_tabSidebar addSubview:b];
        [_tabButtons addObject:b];
        y += 33.0;
    }
    _tabSidebar.contentSize = CGSizeMake(_tabSidebar.bounds.size.width, y + 6.0);
}

- (void)showPage:(int)idx {
    if (idx < 0 || idx >= _pageCount) return;
    _curPage = idx;
    for (int i = 0; i < _pageCount; ++i) {
        _pageScroll[i].hidden = (i != idx);
        UIButton* b = _tabButtons[i];
        [b setTitleColor:(i == idx) ? [UIColor colorWithRed:0.25 green:0.90 blue:1.0 alpha:1.0]
                                    : [UIColor colorWithWhite:0.65 alpha:1.0]
                  forState:UIControlStateNormal];
        if (i == idx) {
            [UIView animateWithDuration:0.18 animations:^{
                self->_tabIndicator.frame = CGRectMake(1, b.frame.origin.y + 4, 3, b.frame.size.height - 8);
            }];
        }
    }
    _menuLocation.text = _pageName[idx];
}

- (void)tabTapped:(UIButton*)sender { [self showPage:(int)sender.tag]; }

- (void)closeMenu { self.hidden = YES; }

- (void)refitForScreen {
    if (!self.superview) return;
    CGRect sb = self.superview.bounds;
    CGFloat pw = MIN(sb.size.width - 24.0, 560.0);
    CGFloat ph = MIN(sb.size.height - 24.0, 340.0);
    self.frame = CGRectMake((sb.size.width - pw) * 0.5, (sb.size.height - ph) * 0.5, pw, ph);
}

- (void)dragMenu:(UIPanGestureRecognizer*)gr {
    CGPoint delta = [gr translationInView:self.superview];
    self.center = CGPointMake(self.center.x + delta.x, self.center.y + delta.y);
    [gr setTranslation:CGPointZero inView:self.superview];
}

// --- Control handlers ---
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
- (void)droneZoom:(UISlider*)sl {
    Poseidon::Settings::Shared().droneZoom = sl.value;
    [self updateLblForSlider:sl prefix:@"Zoom out" fmt:@"%.2fx"];
}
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
