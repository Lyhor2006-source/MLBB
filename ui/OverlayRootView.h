#pragma once

#import <UIKit/UIKit.h>

@class ZGPUView;

@interface AimbotOverlayView : UIView
- (void)runtimeTick;
@end

@interface OverlayRootView : UIView
@property (nonatomic, strong) ZGPUView* gpuView;
@property (nonatomic, strong) AimbotOverlayView* aimView;
- (void)render:(CADisplayLink*)link;
- (void)toggleESP;
@end
