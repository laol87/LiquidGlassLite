#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

static char kLGLSpecularLayerKey;
static char kLGLMaskLayerKey;
static char kLGLObserverAddedKey;

@interface MTMaterialView : UIView
@property (nonatomic, assign) double weighting;
@end

@interface SBDockView : UIView
@end

static BOOL LGLShouldUseLowPowerFallback(void) {
    if (@available(iOS 15.0, *)) {
        if ([NSProcessInfo processInfo].isLowPowerModeEnabled) {
            return YES;
        }
    }
    if (UIAccessibilityIsReduceTransparencyEnabled()) {
        return YES;
    }
    return NO;
}

static BOOL LGLIsEligibleFloatingSurface(UIView *view) {
    if (!view || view.hidden || view.alpha < 0.05) {
        return NO;
    }
    CGRect bounds = view.bounds;
    if (CGRectIsEmpty(bounds) || bounds.size.width < 44.0 || bounds.size.height < 28.0) {
        return NO;
    }
    CGSize screenSize = [UIScreen mainScreen].bounds.size;
    // Skip full-screen dimmers/wallpapers to avoid unnecessary border compositing
    if (bounds.size.width >= screenSize.width - 2.0 && bounds.size.height >= screenSize.height - 2.0) {
        return NO;
    }
    return YES;
}

static void LGLUpdateLiquidGlassRim(UIView *view, CGFloat borderWidth, CGFloat topAlpha, CGFloat bottomAlpha) {
    if (!LGLIsEligibleFloatingSurface(view)) {
        CAGradientLayer *existing = objc_getAssociatedObject(view, &kLGLSpecularLayerKey);
        if (existing) {
            existing.hidden = YES;
        }
        return;
    }

    BOOL lowPower = LGLShouldUseLowPowerFallback();
    CAGradientLayer *rimLayer = objc_getAssociatedObject(view, &kLGLSpecularLayerKey);
    CAShapeLayer *maskLayer = objc_getAssociatedObject(view, &kLGLMaskLayerKey);

    if (!rimLayer) {
        rimLayer = [CAGradientLayer layer];
        rimLayer.name = @"LGLSpecularRim";
        rimLayer.startPoint = CGPointMake(0.0, 0.0);
        rimLayer.endPoint = CGPointMake(1.0, 1.0);
        rimLayer.locations = @[@0.0, @0.38, @0.65, @1.0];
        rimLayer.allowsGroupOpacity = NO;

        maskLayer = [CAShapeLayer layer];
        maskLayer.fillColor = [UIColor clearColor].CGColor;
        maskLayer.strokeColor = [UIColor whiteColor].CGColor;
        rimLayer.mask = maskLayer;

        [view.layer addSublayer:rimLayer];
        objc_setAssociatedObject(view, &kLGLSpecularLayerKey, rimLayer, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(view, &kLGLMaskLayerKey, maskLayer, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    if (lowPower) {
        rimLayer.hidden = YES;
        return;
    }

    rimLayer.hidden = NO;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];

    CGRect bounds = view.bounds;
    rimLayer.frame = bounds;
    maskLayer.frame = bounds;

    CGFloat radius = view.layer.cornerRadius;
    if (radius <= 0.0) {
        radius = MIN(bounds.size.width, bounds.size.height) * 0.22;
        if (radius > 28.0) radius = 28.0;
    }

    CGRect insetBounds = CGRectInset(bounds, borderWidth * 0.5, borderWidth * 0.5);
    UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:insetBounds cornerRadius:MAX(0.0, radius - borderWidth * 0.5)];
    maskLayer.path = path.CGPath;
    maskLayer.lineWidth = borderWidth;

    rimLayer.colors = @[
        (id)[UIColor colorWithWhite:1.0 alpha:topAlpha].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:topAlpha * 0.18].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:bottomAlpha * 0.25].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:bottomAlpha].CGColor
    ];

    [CATransaction commit];

    if (!objc_getAssociatedObject(view, &kLGLObserverAddedKey)) {
        objc_setAssociatedObject(view, &kLGLObserverAddedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        __weak UIView *weakView = view;
        [[NSNotificationCenter defaultCenter] addObserverForName:NSProcessInfoPowerStateDidChangeNotification
                                                          object:nil
                                                           queue:[NSOperationQueue mainQueue]
                                                      usingBlock:^(NSNotification * _Nonnull note) {
            UIView *strongView = weakView;
            if (strongView) {
                [strongView setNeedsLayout];
            }
        }];
    }
}

%hook MTMaterialView

- (void)layoutSubviews {
    %orig;
    // Reuse iOS native MTMaterialView blur without stacking extra backdrop passes.
    LGLUpdateLiquidGlassRim(self, 1.15, 0.52, 0.28);
}

%end

%hook SBDockView

- (void)layoutSubviews {
    %orig;
    for (UIView *subview in self.subviews) {
        if ([subview isKindOfClass:%c(MTMaterialView)] || [NSStringFromClass([subview class]) containsString:@"Backdrop"] || [NSStringFromClass([subview class]) containsString:@"WallpaperEffect"]) {
            if (@available(iOS 13.0, *)) {
                subview.layer.cornerCurve = kCACornerCurveContinuous;
            }
            LGLUpdateLiquidGlassRim(subview, 1.35, 0.62, 0.34);
        }
    }
}

%end

%ctor {
    @autoreleasepool {
        %init;
    }
}
