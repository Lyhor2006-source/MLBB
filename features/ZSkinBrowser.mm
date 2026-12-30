#import "ZSkinBrowser.h"

@implementation ZSkinCard
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.contentView.backgroundColor = [UIColor colorWithRed:0.09 green:0.10 blue:0.15 alpha:1.0];
        self.contentView.layer.cornerRadius = 10.0;
        self.contentView.clipsToBounds = YES;

        _artwork = [[UIImageView alloc] initWithFrame:CGRectZero];
        _artwork.contentMode = UIViewContentModeScaleAspectFill;
        _artwork.clipsToBounds = YES;
        [self.contentView addSubview:_artwork];

        _placeholder = [[UILabel alloc] initWithFrame:CGRectZero];
        _placeholder.text = @"NO ART";
        _placeholder.textAlignment = NSTextAlignmentCenter;
        _placeholder.font = [UIFont systemFontOfSize:10.0 weight:UIFontWeightSemibold];
        _placeholder.textColor = [UIColor colorWithWhite:0.5 alpha:1.0];
        [self.contentView addSubview:_placeholder];

        _hero = [[UILabel alloc] initWithFrame:CGRectZero];
        _hero.font = [UIFont boldSystemFontOfSize:11.0];
        _hero.textColor = [UIColor whiteColor];
        [self.contentView addSubview:_hero];

        _skin = [[UILabel alloc] initWithFrame:CGRectZero];
        _skin.font = [UIFont systemFontOfSize:10.0];
        _skin.textColor = [UIColor colorWithWhite:0.78 alpha:1.0];
        [self.contentView addSubview:_skin];

        _badge = [[UILabel alloc] initWithFrame:CGRectZero];
        _badge.font = [UIFont boldSystemFontOfSize:9.0];
        _badge.textColor = [UIColor blackColor];
        _badge.backgroundColor = [UIColor colorWithRed:0.20 green:0.90 blue:1.0 alpha:1.0];
        _badge.textAlignment = NSTextAlignmentCenter;
        _badge.layer.cornerRadius = 4.0;
        _badge.clipsToBounds = YES;
        _badge.hidden = YES;
        [self.contentView addSubview:_badge];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGRect b = self.contentView.bounds;
    CGFloat imgH = MAX(40.0, b.size.height - 38.0);
    _artwork.frame = CGRectMake(0, 0, b.size.width, imgH);
    _placeholder.frame = _artwork.frame;
    _hero.frame = CGRectMake(6, imgH + 3, b.size.width - 12, 15);
    _skin.frame = CGRectMake(6, imgH + 18, b.size.width - 12, 14);
    _badge.frame = CGRectMake(6, 6, 56, 16);
}

- (void)showImage:(UIImage*)img missing:(BOOL)missing {
    _artwork.image = img;
    _artwork.hidden = (img == nil);
    _placeholder.hidden = (img != nil && !missing);
}

- (void)markChosen:(BOOL)chosen {
    self.contentView.layer.borderWidth = chosen ? 1.8 : 0.6;
    self.contentView.layer.borderColor = chosen
        ? [UIColor colorWithRed:0.20 green:0.90 blue:1.0 alpha:1.0].CGColor
        : [UIColor colorWithWhite:1.0 alpha:0.12].CGColor;
}

- (void)prepareForReuse {
    [super prepareForReuse];
    _artwork.image = nil;
    _badge.hidden = YES;
    [self markChosen:NO];
}
@end

@implementation ZSkinBrowser {
    UILabel* _heading;
    UITextField* _search;
    UICollectionView* _gallery;
    UIButton* _applyButton;
    UIButton* _restoreButton;
    UIButton* _closeButton;
}

+ (NSArray<NSDictionary*>*)BuiltinSkins {
    return @[
        @{ @"key": @"gusion_kof",   @"hero": @"Gusion",      @"skin": @"KOF" },
        @{ @"key": @"fanny_legend", @"hero": @"Fanny",       @"skin": @"Legend" },
        @{ @"key": @"granger_cos",  @"hero": @"Granger",     @"skin": @"Cosmic" },
        @{ @"key": @"ling_col",     @"hero": @"Ling",        @"skin": @"Collector" },
        @{ @"key": @"gord_legend",  @"hero": @"Gord",        @"skin": @"Legend" },
        @{ @"key": @"yss_col",      @"hero": @"Yi Sun-shin", @"skin": @"Collector" },
        @{ @"key": @"kagura_leg",   @"hero": @"Kagura",      @"skin": @"Legend" },
        @{ @"key": @"fanny_mikasa", @"hero": @"Fanny",       @"skin": @"Mikasa" },
    ];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.05 green:0.06 blue:0.09 alpha:0.97];

    _heading = [[UILabel alloc] initWithFrame:CGRectZero];
    _heading.text = @"Custom Skin Injection";
    _heading.font = [UIFont boldSystemFontOfSize:17.0];
    _heading.textColor = [UIColor whiteColor];
    [self.view addSubview:_heading];

    _closeButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [_closeButton setTitle:@"Close" forState:UIControlStateNormal];
    [_closeButton addTarget:self action:@selector(closeBrowser) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:_closeButton];

    _search = [[UITextField alloc] initWithFrame:CGRectZero];
    _search.placeholder = @"Search hero or skin...";
    _search.textColor = [UIColor whiteColor];
    _search.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.08];
    _search.layer.cornerRadius = 8.0;
    _search.delegate = self;
    [_search addTarget:self action:@selector(filterCatalog) forControlEvents:UIControlEventEditingChanged];
    [self.view addSubview:_search];

    UICollectionViewFlowLayout* layout = [UICollectionViewFlowLayout new];
    layout.minimumLineSpacing = 10.0;
    layout.minimumInteritemSpacing = 10.0;
    _gallery = [[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:layout];
    _gallery.backgroundColor = [UIColor clearColor];
    _gallery.dataSource = self;
    _gallery.delegate = self;
    [_gallery registerClass:[ZSkinCard class] forCellWithReuseIdentifier:@"ZSkinCard"];
    [self.view addSubview:_gallery];

    _applyButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [_applyButton setTitle:@"Apply Selected" forState:UIControlStateNormal];
    [_applyButton addTarget:self action:@selector(installSelected) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:_applyButton];

    _restoreButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [_restoreButton setTitle:@"Restore Original" forState:UIControlStateNormal];
    [_restoreButton addTarget:self action:@selector(restoreOriginal) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:_restoreButton];

    [self loadCatalog];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGRect b = self.view.bounds;
    _heading.frame = CGRectMake(18, 16, b.size.width - 110, 26);
    _closeButton.frame = CGRectMake(b.size.width - 84, 14, 70, 30);
    _search.frame = CGRectMake(18, 50, b.size.width - 36, 32);
    _gallery.frame = CGRectMake(18, 92, b.size.width - 36, b.size.height - 146);
    _applyButton.frame = CGRectMake(18, b.size.height - 44, 140, 32);
    _restoreButton.frame = CGRectMake(170, b.size.height - 44, 140, 32);
}

- (void)loadCatalog {
    _rows = [ZSkinBrowser BuiltinSkins];
    [self filterCatalog];
}

- (void)filterCatalog {
    NSString* q = [_search.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]].lowercaseString;
    if (!q.length) {
        _filtered = _rows;
    } else {
        NSMutableArray* out = [NSMutableArray array];
        for (NSDictionary* row in _rows) {
            NSString* h = [row[@"hero"] lowercaseString];
            NSString* s = [row[@"skin"] lowercaseString];
            if ([h containsString:q] || [s containsString:q]) [out addObject:row];
        }
        _filtered = out;
    }
    [_gallery reloadData];
}

- (NSInteger)collectionView:(UICollectionView*)cv numberOfItemsInSection:(NSInteger)section {
    return (NSInteger)_filtered.count;
}

- (__kindof UICollectionViewCell*)collectionView:(UICollectionView*)cv cellForItemAtIndexPath:(NSIndexPath*)ip {
    ZSkinCard* cell = [cv dequeueReusableCellWithReuseIdentifier:@"ZSkinCard" forIndexPath:ip];
    NSDictionary* d = _filtered[ip.item];
    cell.skinKey = d[@"key"];
    cell.hero.text = d[@"hero"];
    cell.skin.text = d[@"skin"];
    [cell showImage:nil missing:YES];
    [cell markChosen:[cell.skinKey isEqualToString:_selectedSkin[@"key"]]];
    return cell;
}

- (CGSize)collectionView:(UICollectionView*)cv layout:(UICollectionViewLayout*)layout sizeForItemAtIndexPath:(NSIndexPath*)ip {
    return CGSizeMake(140, 120);
}

- (void)collectionView:(UICollectionView*)cv didSelectItemAtIndexPath:(NSIndexPath*)ip {
    _selectedSkin = _filtered[ip.item];
    [cv reloadData];
}

- (BOOL)textFieldShouldReturn:(UITextField*)tf {
    [tf resignFirstResponder];
    return YES;
}

- (void)installSelected {
    if (!_selectedSkin) return;
    _installedKey = _selectedSkin[@"key"];
}

- (void)restoreOriginal {
    _installedKey = nil;
}

- (void)closeBrowser {
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end
