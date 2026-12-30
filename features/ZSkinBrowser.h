#pragma once

#import <UIKit/UIKit.h>

@interface ZSkinCard : UICollectionViewCell
@property (nonatomic, strong) UIImageView* artwork;
@property (nonatomic, strong) UILabel* placeholder;
@property (nonatomic, strong) UILabel* hero;
@property (nonatomic, strong) UILabel* skin;
@property (nonatomic, strong) UILabel* badge;
@property (nonatomic, copy) NSString* skinKey;
- (void)showImage:(UIImage*)img missing:(BOOL)missing;
- (void)markChosen:(BOOL)chosen;
@end

@interface ZSkinBrowser : UIViewController <UICollectionViewDataSource, UICollectionViewDelegateFlowLayout, UITextFieldDelegate>
@property (nonatomic, copy) void (^prepare)(void);
@property (nonatomic, strong) NSArray* rows;
@property (nonatomic, strong) NSArray* filtered;
@property (nonatomic, strong) NSDictionary* selectedSkin;
@property (nonatomic, copy) NSString* installedKey;
@end
