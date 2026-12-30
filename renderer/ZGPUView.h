#pragma once

#import <UIKit/UIKit.h>
#import <Metal/Metal.h>
#import <QuartzCore/CAMetalLayer.h>
#include <vector>

struct ZGV {
    float x, y;
    float r, g, b, a;
};

struct ZTV {
    float x, y;
    float u, v;
};

struct ZTextDraw {
    id<MTLTexture> tex;
    float x, y, w, h;
    int mode; // 0 = alpha blended quad, 1 = circular-masked icon quad
};

@interface ZTexEntry : NSObject
@property (nonatomic, strong) id<MTLTexture> tex;
@property (nonatomic, assign) float w;
@property (nonatomic, assign) float h;
@end

@interface ZGPUView : UIView
- (BOOL)ready;
- (void)beginW:(float)w h:(float)h;
- (void)ndcX:(float)x y:(float)y out:(float*)outXY;
- (void)v:(float)x y:(float)y r:(float)r g:(float)g b:(float)b a:(float)a;
- (void)rect:(float)x y:(float)y w:(float)w h:(float)h r:(float)r g:(float)g b:(float)b a:(float)a;
- (void)frame:(float)x y:(float)y w:(float)w h:(float)h t:(float)t r:(float)r g:(float)g b:(float)b a:(float)a;
- (void)line:(float)x0 y0:(float)y0 x1:(float)x1 y1:(float)y1 t:(float)t r:(float)r g:(float)g b:(float)b a:(float)a;
- (void)disc:(float)x y:(float)y radius:(float)radius r:(float)r g:(float)g b:(float)b a:(float)a;
- (void)arc:(float)x y:(float)y radius:(float)radius t:(float)t a0:(float)a0 a1:(float)a1 r:(float)r g:(float)g b:(float)b a:(float)a;
- (void)tri:(float)x0 y0:(float)y0 x1:(float)x1 y1:(float)y1 x2:(float)x2 y2:(float)y2 r:(float)r g:(float)g b:(float)b a:(float)a;
- (ZTexEntry*)texFor:(NSString*)text size:(double)size bold:(BOOL)bold r:(double)r g:(double)g b:(double)b a:(double)a;
- (ZTexEntry*)texFor:(NSString*)text font:(UIFont*)font outline:(double)outline r:(double)r g:(double)g b:(double)b a:(double)a;
- (float)textAt:(NSString*)text x:(float)x y:(float)y size:(float)size bold:(BOOL)bold anchor:(int)anchor r:(float)r g:(float)g b:(float)b a:(float)a;
- (float)textAt:(NSString*)text x:(float)x y:(float)y font:(UIFont*)font outline:(double)outline anchor:(int)anchor r:(float)r g:(float)g b:(float)b a:(float)a;
- (id<MTLTexture>)buildTexFromUIImage:(UIImage*)img;
- (id<MTLTexture>)texForUIImage:(UIImage*)img;
- (id<MTLTexture>)texForCGImage:(CGImageRef)cgImg;
- (void)queueTex:(id<MTLTexture>)tex x:(float)x y:(float)y w:(float)w h:(float)h mode:(int)mode;
- (void)imageAt:(UIImage*)img x:(float)x y:(float)y w:(float)w h:(float)h circle:(BOOL)circle;
- (void)imageCGAt:(CGImageRef)cgImg x:(float)x y:(float)y w:(float)w h:(float)h circle:(BOOL)circle;
- (void)endFrame;
@end
