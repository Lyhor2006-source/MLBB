#pragma once

#import <UIKit/UIKit.h>

@interface OverlayMenuPanel : UIView
- (void)showPage:(int)idx;
- (void)closeMenu;
- (void)refitForScreen;
@end
