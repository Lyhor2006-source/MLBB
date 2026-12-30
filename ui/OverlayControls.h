#pragma once

#import <UIKit/UIKit.h>

@interface ZChip : UIControl
- (void)setTitle:(NSString*)title;
- (void)setIconKind:(NSString*)iconKind;
- (void)setTint:(UIColor*)tint;
- (void)setOn:(BOOL)on;
- (void)setOn:(BOOL)on animated:(BOOL)animated;
- (void)setLocked:(BOOL)locked;
- (void)restyleAnimated:(BOOL)animated;
- (void)popOn;
- (BOOL)isOn;
- (NSString*)title;
- (UIColor*)tint;
- (BOOL)locked;
@end

@interface ZInfoButton : UIButton
@property (nonatomic, copy) NSString* info;
@property (nonatomic, copy) NSString* infoTitle;
@end

@interface ZClRowTapper : NSObject
- (void)cardTapped:(UITapGestureRecognizer*)gr;
@end

@interface ZPageBox : UIView
@end

@interface ZBoxPreview : UIView
@property (nonatomic, assign) int previewMode; // 0 = Box, 1 = HP, 2 = Name
@property (nonatomic, assign) int style;
@property (nonatomic, assign) float lineW;
@property (nonatomic, assign) int colorA;
@property (nonatomic, assign) int colorB;
@end

@interface ZDraftView : UIView
@end
