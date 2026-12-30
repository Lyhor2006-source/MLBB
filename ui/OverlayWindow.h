#pragma once

#import <UIKit/UIKit.h>

@interface OverlayPassthroughWindow : UIWindow
@end

@interface OverlayRotateController : UIViewController
@end

@interface OverlaySecureField : UITextField
@property (nonatomic, strong) UIView* zCanvas;
@end

@interface OverlayGestureTapView : UIView
@end

@interface ZNeonFrameView : UIView
@end

@interface ZNewYearArt : UIView
@end

@interface OverlayIntroView : UIView
@property (nonatomic, strong) CADisplayLink* link;
@property (nonatomic, assign) double shownAt;
@property (nonatomic, assign) double holdStart;
@property (nonatomic, assign) float progress;
@property (nonatomic, assign) BOOL success;
@property (nonatomic, assign) double successAt;
@end

@interface ZProgHUD : NSObject
@property (nonatomic, strong) UIWindow* win;
@property (nonatomic, strong) UIView* card;
@property (nonatomic, strong) UILabel* titleLbl;
@property (nonatomic, strong) UILabel* detailLbl;
@property (nonatomic, strong) UIProgressView* bar;
@property (nonatomic, strong) UIActivityIndicatorView* spin;
@property (nonatomic, assign) NSUInteger token;
- (void)ensureUI;
- (void)begin:(NSString*)title;
- (void)setFrac:(float)frac detail:(NSString*)detail;
- (void)busy:(NSString*)title detail:(NSString*)detail;
- (void)finish:(NSString*)detail success:(BOOL)ok;
@end
