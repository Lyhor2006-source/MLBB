#import <UIKit/UIKit.h>
#import <mach-o/dyld.h>
#import "PoseidonConfig.h"
#import "PoseidonMemory.h"
#import "OverlayWindow.h"
#import "OverlayRootView.h"
#import "OverlayMenuPanel.h"

namespace Poseidon { namespace AntiCheat {
void InstallAllBypasses(uintptr_t selfImageBase, uintptr_t selfImageEnd);
}}

@interface PoseidonCoordinator : NSObject
@property (nonatomic, strong) OverlayPassthroughWindow* window;
@property (nonatomic, strong) OverlayRotateController* vc;
@property (nonatomic, strong) OverlaySecureField* secureField;
@property (nonatomic, strong) OverlayRootView* rootView;
@property (nonatomic, strong) OverlayMenuPanel* menuPanel;
@property (nonatomic, strong) OverlayGestureTapView* togglePill;
+ (instancetype)shared;
- (void)installWhenReady;
@end

@implementation PoseidonCoordinator

+ (instancetype)shared {
    static PoseidonCoordinator* inst;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ inst = [PoseidonCoordinator new]; });
    return inst;
}

- (void)installWhenReady {
    if (_window) return;
    UIWindow* gameWin = nil;
    UIWindowScene* gameScene = nil;
    if (@available(iOS 13.0, *)) {
        for (UIScene* scene in [UIApplication sharedApplication].connectedScenes) {
            if (![scene isKindOfClass:[UIWindowScene class]]) continue;
            UIWindowScene* ws = (UIWindowScene*)scene;
            for (UIWindow* w in ws.windows) {
                if (w.isKeyWindow || !gameWin) {
                    gameWin = w;
                    gameScene = ws;
                    if (w.isKeyWindow) break;
                }
            }
            if (gameWin.isKeyWindow) break;
        }
    }
    if (!gameWin) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [self installWhenReady];
        });
        return;
    }

    CGRect bounds = gameWin.bounds;
    if (@available(iOS 13.0, *)) {
        _window = gameScene
            ? [[OverlayPassthroughWindow alloc] initWithWindowScene:gameScene]
            : [[OverlayPassthroughWindow alloc] initWithFrame:bounds];
    } else {
        _window = [[OverlayPassthroughWindow alloc] initWithFrame:bounds];
    }
    _window.frame = bounds;
    _window.windowLevel = UIWindowLevelStatusBar + 100.0;
    _vc = [OverlayRotateController new];
    _vc.view.backgroundColor = [UIColor clearColor];
    _window.rootViewController = _vc;

    _secureField = [[OverlaySecureField alloc] initWithFrame:bounds];
    _secureField.borderStyle = UITextBorderStyleNone;
    _secureField.secureTextEntry = YES;
    _secureField.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [_vc.view addSubview:_secureField];
    [_secureField layoutIfNeeded];

    UIView* host = _secureField.zCanvas ?: _vc.view;
    _secureField.secureTextEntry = Poseidon::Settings::Shared().hideFromCapture || Poseidon::Settings::Shared().streamerMode;
    _rootView = [[OverlayRootView alloc] initWithFrame:bounds];
    _rootView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [host addSubview:_rootView];

    CGFloat pw = MIN(bounds.size.width - 24.0, 640.0);
    CGFloat ph = MIN(bounds.size.height - 28.0, 344.0);
    _menuPanel = [[OverlayMenuPanel alloc] initWithFrame:CGRectMake((bounds.size.width - pw) * 0.5, (bounds.size.height - ph) * 0.5, pw, ph)];
    _menuPanel.hidden = NO;
    [host addSubview:_menuPanel];

    _togglePill = [[OverlayGestureTapView alloc] initWithFrame:CGRectMake(bounds.size.width - 60.0, 64.0, 52.0, 52.0)];
    [host addSubview:_togglePill];

    [[NSNotificationCenter defaultCenter] addObserverForName:@"PoseidonToggleMenuNotification"
                                                      object:nil
                                                       queue:[NSOperationQueue mainQueue]
                                                  usingBlock:^(NSNotification* n) {
        self.menuPanel.hidden = !self.menuPanel.hidden;
    }];

    [[NSNotificationCenter defaultCenter] addObserverForName:@"PoseidonCaptureSettingChanged"
                                                      object:nil
                                                       queue:[NSOperationQueue mainQueue]
                                                  usingBlock:^(NSNotification* n) {
        const Poseidon::Settings& s = Poseidon::Settings::Shared();
        self.secureField.secureTextEntry = (s.hideFromCapture || s.streamerMode);
    }];

    _window.hidden = NO;
}

@end

__attribute__((constructor))
static void PoseidonMainEntry(void) {
    Poseidon::Settings& s = Poseidon::Settings::Shared();
    s.licenseOk = true;
    s.configOk = true;
    s.configVersion = 1;
    s.LoadDefaults(0);

    Poseidon::AntiCheat::InstallAllBypasses(0, 0);

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [[PoseidonCoordinator shared] installWhenReady];
    });
}
