#import "ZGPUView.h"
#include <cmath>
#include <cstring>

// Verbatim Metal shader source recovered from libswiftCompatibility56.dylib (__TEXT.__payload)
static NSString* const kZGPUShaderSource = @R"MSL(
#include <metal_stdlib>
using namespace metal;

struct ZGV { packed_float2 pos; packed_float4 col; };
struct SOut { float4 pos [[position]]; float4 col; };
vertex SOut zgpu_vs(uint vid [[vertex_id]], device const ZGV* v [[buffer(0)]]) {
    SOut o; o.pos = float4(v[vid].pos, 0.0, 1.0); o.col = v[vid].col; return o;
}
fragment half4 zgpu_fs(SOut in [[stage_in]]) {
    return half4(in.col.r * in.col.a, in.col.g * in.col.a, in.col.b * in.col.a, in.col.a);
}

struct ZTV { packed_float2 pos; packed_float2 uv; };
struct TOut { float4 pos [[position]]; float2 uv; };
vertex TOut ztex_vs(uint vid [[vertex_id]], device const ZTV* v [[buffer(0)]]) {
    TOut o; o.pos = float4(v[vid].pos, 0.0, 1.0); o.uv = v[vid].uv; return o;
}
fragment half4 ztex_fs(TOut in [[stage_in]], texture2d<half> tex [[texture(0)]]) {
    constexpr sampler s(coord::normalized, filter::linear);
    return tex.sample(s, in.uv);
}
fragment half4 ztex_fs_circle(TOut in [[stage_in]], texture2d<half> tex [[texture(0)]]) {
    constexpr sampler s(coord::normalized, filter::linear);
    float2 d = in.uv - float2(0.5, 0.5);
    float r2 = dot(d, d);
    half m = (half)(1.0 - smoothstep(0.2401, 0.25, r2));
    return tex.sample(s, in.uv) * m;
}
)MSL";

@implementation ZTexEntry
@end

@implementation ZGPUView {
    id<MTLDevice> _dev;
    id<MTLCommandQueue> _queue;
    id<MTLRenderPipelineState> _pso;
    id<MTLRenderPipelineState> _texPso;
    id<MTLRenderPipelineState> _texCirclePso;
    BOOL _ready;
    double _scale;
    std::vector<ZGV> _verts;
    std::vector<ZTextDraw> _texDraws;
    NSMutableArray* _frameTex;
    NSMutableDictionary* _texCache;
    NSMutableDictionary* _imgCache;
    NSMutableArray* _solidBufs;
    BOOL _drewLast;
    float _w;
    float _h;
}

+ (Class)layerClass {
    return [CAMetalLayer class];
}

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.userInteractionEnabled = NO;
        self.opaque = NO;
        self.backgroundColor = [UIColor clearColor];

        _dev = MTLCreateSystemDefaultDevice();
        if (!_dev) {
            NSLog(@"Metal unavailable - rendering disabled");
            return self;
        }
        _scale = MAX(1.0, [UIScreen mainScreen].scale);
        _frameTex = [NSMutableArray array];
        _texCache = [NSMutableDictionary dictionary];
        _imgCache = [NSMutableDictionary dictionary];
        _solidBufs = [NSMutableArray array];
        _queue = [_dev newCommandQueue];

        CAMetalLayer* ml = (CAMetalLayer*)self.layer;
        ml.device = _dev;
        ml.pixelFormat = MTLPixelFormatBGRA8Unorm;
        ml.framebufferOnly = YES;
        ml.opaque = NO;
        ml.contentsScale = _scale;

        NSError* err = nil;
        id<MTLLibrary> lib = [_dev newLibraryWithSource:kZGPUShaderSource options:nil error:&err];
        if (!lib) {
            NSLog(@"[ZGPU] shader compile failed: %@", err);
            return self;
        }

        auto makePSO = ^id<MTLRenderPipelineState>(NSString* vsName, NSString* fsName, NSString* tag) {
            MTLRenderPipelineDescriptor* desc = [MTLRenderPipelineDescriptor new];
            desc.vertexFunction = [lib newFunctionWithName:vsName];
            desc.fragmentFunction = [lib newFunctionWithName:fsName];
            MTLRenderPipelineColorAttachmentDescriptor* att = desc.colorAttachments[0];
            att.pixelFormat = MTLPixelFormatBGRA8Unorm;
            att.blendingEnabled = YES;
            att.rgbBlendOperation = MTLBlendOperationAdd;
            att.alphaBlendOperation = MTLBlendOperationAdd;
            att.sourceRGBBlendFactor = MTLBlendFactorOne;
            att.destinationRGBBlendFactor = MTLBlendFactorOneMinusSourceAlpha;
            att.sourceAlphaBlendFactor = MTLBlendFactorOne;
            att.destinationAlphaBlendFactor = MTLBlendFactorOneMinusSourceAlpha;
            NSError* perr = nil;
            id<MTLRenderPipelineState> pso = [_dev newRenderPipelineStateWithDescriptor:desc error:&perr];
            if (!pso) NSLog(@"[ZGPU] %@ pipeline failed: %@", tag, perr);
            return pso;
        };

        _pso = makePSO(@"zgpu_vs", @"zgpu_fs", @"solid");
        _texPso = makePSO(@"ztex_vs", @"ztex_fs", @"text");
        _texCirclePso = makePSO(@"ztex_vs", @"ztex_fs_circle", @"circle");
        _ready = (_pso && _texPso && _texCirclePso && _queue);
    }
    return self;
}

- (BOOL)ready { return _ready; }

- (void)beginW:(float)w h:(float)h {
    _w = MAX(1.0f, w);
    _h = MAX(1.0f, h);
    _verts.clear();
    _texDraws.clear();
    [_frameTex removeAllObjects];

    CAMetalLayer* ml = (CAMetalLayer*)self.layer;
    CGSize target = CGSizeMake(_w * _scale, _h * _scale);
    if (!CGSizeEqualToSize(ml.drawableSize, target)) {
        ml.drawableSize = target;
    }
}

- (void)ndcX:(float)x y:(float)y out:(float*)outXY {
    outXY[0] = (x / _w) * 2.0f - 1.0f;
    outXY[1] = 1.0f - (y / _h) * 2.0f;
}

- (void)v:(float)x y:(float)y r:(float)r g:(float)g b:(float)b a:(float)a {
    float ndc[2];
    [self ndcX:x y:y out:ndc];
    _verts.push_back({ ndc[0], ndc[1], r, g, b, a });
}

- (void)tri:(float)x0 y0:(float)y0 x1:(float)x1 y1:(float)y1 x2:(float)x2 y2:(float)y2 r:(float)r g:(float)g b:(float)b a:(float)a {
    [self v:x0 y:y0 r:r g:g b:b a:a];
    [self v:x1 y:y1 r:r g:g b:b a:a];
    [self v:x2 y:y2 r:r g:g b:b a:a];
}

- (void)rect:(float)x y:(float)y w:(float)w h:(float)h r:(float)r g:(float)g b:(float)b a:(float)a {
    [self tri:x y0:y x1:x + w y1:y x2:x + w y2:y + h r:r g:g b:b a:a];
    [self tri:x y0:y x1:x + w y1:y + h x2:x y2:y + h r:r g:g b:b a:a];
}

- (void)frame:(float)x y:(float)y w:(float)w h:(float)h t:(float)t r:(float)r g:(float)g b:(float)b a:(float)a {
    [self rect:x y:y w:w h:t r:r g:g b:b a:a];
    [self rect:x y:y + h - t w:w h:t r:r g:g b:b a:a];
    [self rect:x y:y + t w:t h:MAX(0.0f, h - 2.0f * t) r:r g:g b:b a:a];
    [self rect:x + w - t y:y + t w:t h:MAX(0.0f, h - 2.0f * t) r:r g:g b:b a:a];
}

- (void)line:(float)x0 y0:(float)y0 x1:(float)x1 y1:(float)y1 t:(float)t r:(float)r g:(float)g b:(float)b a:(float)a {
    float dx = x1 - x0;
    float dy = y1 - y0;
    float len = std::hypotf(dx, dy);
    if (len < 1e-4f) return;
    float nx = (-dy / len) * (t * 0.5f);
    float ny = (dx / len) * (t * 0.5f);
    [self tri:x0 + nx y0:y0 + ny x1:x1 + nx y1:y1 + ny x2:x1 - nx y2:y1 - ny r:r g:g b:b a:a];
    [self tri:x0 + nx y0:y0 + ny x1:x1 - nx y1:y1 - ny x2:x0 - nx y2:y0 - ny r:r g:g b:b a:a];
}

- (void)disc:(float)x y:(float)y radius:(float)radius r:(float)r g:(float)g b:(float)b a:(float)a {
    constexpr int kSegs = 24;
    for (int i = 0; i < kSegs; ++i) {
        float th0 = (2.0f * M_PI * i) / kSegs;
        float th1 = (2.0f * M_PI * (i + 1)) / kSegs;
        [self tri:x y0:y
               x1:x + std::cosf(th0) * radius y1:y + std::sinf(th0) * radius
               x2:x + std::cosf(th1) * radius y2:y + std::sinf(th1) * radius
                r:r g:g b:b a:a];
    }
}

- (void)arc:(float)x y:(float)y radius:(float)radius t:(float)t a0:(float)a0 a1:(float)a1 r:(float)r g:(float)g b:(float)b a:(float)a {
    constexpr int kSegs = 28;
    float rIn = MAX(0.5f, radius - t * 0.5f);
    float rOut = radius + t * 0.5f;
    for (int i = 0; i < kSegs; ++i) {
        float u0 = a0 + (a1 - a0) * (float)i / kSegs;
        float u1 = a0 + (a1 - a0) * (float)(i + 1) / kSegs;
        float ix0 = x + std::cosf(u0) * rIn, iy0 = y + std::sinf(u0) * rIn;
        float ox0 = x + std::cosf(u0) * rOut, oy0 = y + std::sinf(u0) * rOut;
        float ix1 = x + std::cosf(u1) * rIn, iy1 = y + std::sinf(u1) * rIn;
        float ox1 = x + std::cosf(u1) * rOut, oy1 = y + std::sinf(u1) * rOut;
        [self tri:ix0 y0:iy0 x1:ox0 y1:oy0 x2:ox1 y2:oy1 r:r g:g b:b a:a];
        [self tri:ix0 y0:iy0 x1:ox1 y1:oy1 x2:ix1 y2:iy1 r:r g:g b:b a:a];
    }
}

- (ZTexEntry*)texFor:(NSString*)text size:(double)size bold:(BOOL)bold r:(double)r g:(double)g b:(double)b a:(double)a {
    UIFont* font = bold ? [UIFont boldSystemFontOfSize:size] : [UIFont systemFontOfSize:size];
    return [self texFor:text font:font outline:1.0 r:r g:g b:b a:a];
}

- (ZTexEntry*)texFor:(NSString*)text font:(UIFont*)font outline:(double)outline r:(double)r g:(double)g b:(double)b a:(double)a {
    if (!text.length || !_dev) return nil;
    NSString* key = [NSString stringWithFormat:@"%@|%.1f|%.2f|%02X%02X%02X%02X|%@",
                     font.fontName, (double)font.pointSize, outline,
                     (unsigned)(r * 255), (unsigned)(g * 255), (unsigned)(b * 255), (unsigned)(a * 255), text];
    ZTexEntry* cached = _texCache[key];
    if (cached) return cached;

    UIColor* fg = [UIColor colorWithRed:r green:g blue:b alpha:a];
    NSMutableDictionary* attrs = [@{
        NSFontAttributeName: font,
        NSForegroundColorAttributeName: fg
    } mutableCopy];
    if (outline > 0.05) {
        attrs[NSStrokeColorAttributeName] = [UIColor colorWithWhite:0.0 alpha:a];
        attrs[NSStrokeWidthAttributeName] = @(-outline * 2.0);
    }
    CGSize sz = [text sizeWithAttributes:attrs];
    int pw = MAX(2, (int)std::ceil(sz.width * _scale) + 4);
    int ph = MAX(2, (int)std::ceil(sz.height * _scale) + 4);

    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx = CGBitmapContextCreate(nullptr, pw, ph, 8, pw * 4, cs,
                                             (uint32_t)kCGImageAlphaPremultipliedLast | (uint32_t)kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(cs);
    if (!ctx) return nil;

    CGContextTranslateCTM(ctx, 0.0, (CGFloat)ph);
    CGContextScaleCTM(ctx, _scale, -_scale);
    UIGraphicsPushContext(ctx);
    [text drawAtPoint:CGPointMake(1.0, 1.0) withAttributes:attrs];
    UIGraphicsPopContext();

    MTLTextureDescriptor* td = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatRGBA8Unorm
                                                                                  width:pw height:ph mipmapped:NO];
    id<MTLTexture> tex = [_dev newTextureWithDescriptor:td];
    [tex replaceRegion:MTLRegionMake2D(0, 0, pw, ph) mipmapLevel:0
             withBytes:CGBitmapContextGetData(ctx) bytesPerRow:pw * 4];
    CGContextRelease(ctx);

    ZTexEntry* entry = [ZTexEntry new];
    entry.tex = tex;
    entry.w = (float)(pw / _scale);
    entry.h = (float)(ph / _scale);
    if (_texCache.count > 512) [_texCache removeAllObjects];
    _texCache[key] = entry;
    return entry;
}

- (float)textAt:(NSString*)text x:(float)x y:(float)y size:(float)size bold:(BOOL)bold anchor:(int)anchor r:(float)r g:(float)g b:(float)b a:(float)a {
    UIFont* font = bold ? [UIFont boldSystemFontOfSize:size] : [UIFont systemFontOfSize:size];
    return [self textAt:text x:x y:y font:font outline:1.0 anchor:anchor r:r g:g b:b a:a];
}

- (float)textAt:(NSString*)text x:(float)x y:(float)y font:(UIFont*)font outline:(double)outline anchor:(int)anchor r:(float)r g:(float)g b:(float)b a:(float)a {
    ZTexEntry* e = [self texFor:text font:font outline:outline r:r g:g b:b a:a];
    if (!e || !e.tex) return 0.0f;
    float drawX = x;
    if (anchor == 1) drawX -= e.w * 0.5f;
    else if (anchor == 2) drawX -= e.w;
    [self queueTex:e.tex x:drawX y:y w:e.w h:e.h mode:0];
    return e.w;
}

- (id<MTLTexture>)buildTexFromUIImage:(UIImage*)img {
    return img.CGImage ? [self texForCGImage:img.CGImage] : nil;
}

- (id<MTLTexture>)texForUIImage:(UIImage*)img {
    if (!img) return nil;
    NSNumber* key = @((uintptr_t)(__bridge void*)img);
    id<MTLTexture> t = _imgCache[key];
    if (t) return t;
    t = [self buildTexFromUIImage:img];
    if (t) _imgCache[key] = t;
    return t;
}

- (id<MTLTexture>)texForCGImage:(CGImageRef)cgImg {
    if (!cgImg || !_dev) return nil;
    size_t w = CGImageGetWidth(cgImg);
    size_t h = CGImageGetHeight(cgImg);
    if (!w || !h) return nil;
    std::vector<uint8_t> buf(w * h * 4, 0);
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx = CGBitmapContextCreate(buf.data(), w, h, 8, w * 4, cs,
                                             (uint32_t)kCGImageAlphaPremultipliedLast | (uint32_t)kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(cs);
    if (!ctx) return nil;
    CGContextDrawImage(ctx, CGRectMake(0, 0, w, h), cgImg);
    CGContextRelease(ctx);
    MTLTextureDescriptor* td = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatRGBA8Unorm
                                                                                  width:w height:h mipmapped:NO];
    id<MTLTexture> tex = [_dev newTextureWithDescriptor:td];
    [tex replaceRegion:MTLRegionMake2D(0, 0, w, h) mipmapLevel:0 withBytes:buf.data() bytesPerRow:w * 4];
    return tex;
}

- (void)queueTex:(id<MTLTexture>)tex x:(float)x y:(float)y w:(float)w h:(float)h mode:(int)mode {
    if (!tex) return;
    [_frameTex addObject:tex];
    _texDraws.push_back({ tex, x, y, w, h, mode });
}

- (void)imageAt:(UIImage*)img x:(float)x y:(float)y w:(float)w h:(float)h circle:(BOOL)circle {
    id<MTLTexture> tex = [self texForUIImage:img];
    if (tex) [self queueTex:tex x:x y:y w:w h:h mode:circle ? 1 : 0];
}

- (void)imageCGAt:(CGImageRef)cgImg x:(float)x y:(float)y w:(float)w h:(float)h circle:(BOOL)circle {
    id<MTLTexture> tex = [self texForCGImage:cgImg];
    if (tex) [self queueTex:tex x:x y:y w:w h:h mode:circle ? 1 : 0];
}

- (void)endFrame {
    if (!_ready) return;
    if (_verts.empty() && _texDraws.empty() && !_drewLast) return;

    CAMetalLayer* ml = (CAMetalLayer*)self.layer;
    id<CAMetalDrawable> drawable = [ml nextDrawable];
    if (!drawable) return;

    MTLRenderPassDescriptor* rpd = [MTLRenderPassDescriptor renderPassDescriptor];
    rpd.colorAttachments[0].texture = drawable.texture;
    rpd.colorAttachments[0].loadAction = MTLLoadActionClear;
    rpd.colorAttachments[0].storeAction = MTLStoreActionStore;
    rpd.colorAttachments[0].clearColor = MTLClearColorMake(0, 0, 0, 0);

    id<MTLCommandBuffer> cb = [_queue commandBuffer];
    id<MTLRenderCommandEncoder> enc = [cb renderCommandEncoderWithDescriptor:rpd];

    if (!_verts.empty()) {
        size_t bytes = _verts.size() * sizeof(ZGV);
        id<MTLBuffer> vbuf = [_dev newBufferWithBytes:_verts.data() length:bytes options:MTLResourceStorageModeShared];
        [enc setRenderPipelineState:_pso];
        [enc setVertexBuffer:vbuf offset:0 atIndex:0];
        [enc drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:_verts.size()];
    }

    for (const ZTextDraw& td : _texDraws) {
        float x0[2], x1[2];
        [self ndcX:td.x y:td.y out:x0];
        [self ndcX:td.x + td.w y:td.y + td.h out:x1];
        ZTV quad[6] = {
            { x0[0], x0[1], 0.0f, 0.0f },
            { x1[0], x0[1], 1.0f, 0.0f },
            { x1[0], x1[1], 1.0f, 1.0f },
            { x0[0], x0[1], 0.0f, 0.0f },
            { x1[0], x1[1], 1.0f, 1.0f },
            { x0[0], x1[1], 0.0f, 1.0f },
        };
        [enc setRenderPipelineState:(td.mode == 1 ? _texCirclePso : _texPso)];
        [enc setVertexBytes:quad length:sizeof(quad) atIndex:0];
        [enc setFragmentTexture:td.tex atIndex:0];
        [enc drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:6];
    }

    [enc endEncoding];
    [cb presentDrawable:drawable];
    [cb commit];

    _drewLast = (!_verts.empty() || !_texDraws.empty());
}

@end
