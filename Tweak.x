
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <string.h>

static char kLGLRimLayerKey;
static char kLGLSheenLayerKey;

static void LGLApplyGlassEffect(UIView *targetView, CGFloat borderWidth, CGFloat topAlpha, CGFloat bottomAlpha, CGFloat sheenAlpha, CGFloat fallbackRadius) {
    @try {
        if (!targetView || !targetView.window || targetView.hidden || targetView.alpha < 0.05) return;

        BOOL lowPower = [NSProcessInfo processInfo].isLowPowerModeEnabled || UIAccessibilityIsReduceTransparencyEnabled();
        CAGradientLayer *rimLayer = objc_getAssociatedObject(targetView, &kLGLRimLayerKey);
        CAGradientLayer *sheenLayer = objc_getAssociatedObject(targetView, &kLGLSheenLayerKey);

        if (lowPower) {
            if (rimLayer) rimLayer.hidden = YES;
            if (sheenLayer) sheenLayer.hidden = YES;
            return;
        }

        CGRect bounds = targetView.bounds;
        if (CGRectIsEmpty(bounds) || CGRectIsNull(bounds) || CGRectIsInfinite(bounds)) return;
        if (bounds.size.width < 50.0 || bounds.size.height < 40.0) return;

        CGSize screenSize = [UIScreen mainScreen].bounds.size;
        if (bounds.size.width >= screenSize.width - 4.0 || bounds.size.height >= screenSize.height * 0.5) return;

        CGFloat radius = targetView.layer.cornerRadius;
        if (radius < 8.0) {
            radius = fallbackRadius;
        }

        if (!sheenLayer) {
            sheenLayer = [CAGradientLayer layer];
            sheenLayer.startPoint = CGPointMake(0.5, 0.0);
            sheenLayer.endPoint = CGPointMake(0.5, 0.65);
            sheenLayer.locations = [NSArray arrayWithObjects:
                [NSNumber numberWithDouble:0.0],
                [NSNumber numberWithDouble:0.45],
                [NSNumber numberWithDouble:1.0], nil];
            sheenLayer.colors = [NSArray arrayWithObjects:
                (__bridge id)[UIColor colorWithWhite:1.0 alpha:sheenAlpha].CGColor,
                (__bridge id)[UIColor colorWithWhite:1.0 alpha:sheenAlpha * 0.25].CGColor,
                (__bridge id)[UIColor colorWithWhite:1.0 alpha:0.0].CGColor, nil];
            [targetView.layer addSublayer:sheenLayer];
            objc_setAssociatedObject(targetView, &kLGLSheenLayerKey, sheenLayer, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }

        if (!rimLayer) {
            rimLayer = [CAGradientLayer layer];
            rimLayer.startPoint = CGPointMake(0.0, 0.0);
            rimLayer.endPoint = CGPointMake(1.0, 1.0);
            rimLayer.locations = [NSArray arrayWithObjects:
                [NSNumber numberWithDouble:0.0],
                [NSNumber numberWithDouble:0.32],
                [NSNumber numberWithDouble:0.68],
                [NSNumber numberWithDouble:1.0], nil];
            rimLayer.colors = [NSArray arrayWithObjects:
                (__bridge id)[UIColor colorWithWhite:1.0 alpha:topAlpha].CGColor,
                (__bridge id)[UIColor colorWithWhite:1.0 alpha:0.14].CGColor,
                (__bridge id)[UIColor colorWithWhite:1.0 alpha:0.10].CGColor,
                (__bridge id)[UIColor colorWithWhite:1.0 alpha:bottomAlpha].CGColor, nil];

            CAShapeLayer *maskLayer = [CAShapeLayer layer];
            maskLayer.fillColor = [UIColor clearColor].CGColor;
            maskLayer.strokeColor = [UIColor whiteColor].CGColor;
            maskLayer.lineWidth = borderWidth;
            rimLayer.mask = maskLayer;

            [targetView.layer addSublayer:rimLayer];
            objc_setAssociatedObject(targetView, &kLGLRimLayerKey, rimLayer, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }

        [CATransaction begin];
        [CATransaction setDisableActions:YES];

        sheenLayer.hidden = NO;
        sheenLayer.frame = bounds;
        sheenLayer.cornerRadius = radius;
        if (@available(iOS 13.0, *)) {
            sheenLayer.cornerCurve = kCACornerCurveContinuous;
        }

        rimLayer.hidden = NO;
        rimLayer.frame = bounds;
        CAShapeLayer *maskLayer = (CAShapeLayer *)rimLayer.mask;
        maskLayer.frame = bounds;
        CGRect insetBounds = CGRectInset(bounds, borderWidth * 0.5, borderWidth * 0.5);
        maskLayer.path = [UIBezierPath bezierPathWithRoundedRect:insetBounds cornerRadius:MAX(0.0, radius - borderWidth * 0.5)].CGPath;

        [CATransaction commit];
    } @catch (NSException *e) {
    }
}

@interface SBDockView : UIView
@end

%hook SBDockView

- (void)didMoveToWindow {
    %orig;
    if (!self.window) return;
    __weak SBDockView *weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.15 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        SBDockView *strongSelf = weakSelf;
        if (!strongSelf || !strongSelf.window) return;
        for (UIView *subview in strongSelf.subviews) {
            if (subview.bounds.size.width > 250.0 && subview.bounds.size.height > 60.0 && subview.bounds.size.height < 140.0) {
                const char *clsName = class_getName([subview class]);
                if (clsName && (strstr(clsName, "Material") || strstr(clsName, "Backdrop") || strstr(clsName, "WallpaperEffect"))) {
                    subview.alpha = 0.88;
                    LGLApplyGlassEffect(subview, 1.5, 0.85, 0.55, 0.22, 34.0);
                    break;
                }
            }
        }
    });
}

%end

@interface NCNotificationShortLookView : UIView
@end

%hook NCNotificationShortLookView

- (void)didMoveToWindow {
    %orig;
    if (!self.window) return;
    __weak NCNotificationShortLookView *weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.08 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        NCNotificationShortLookView *strongSelf = weakSelf;
        if (!strongSelf || !strongSelf.window) return;
        LGLApplyGlassEffect(strongSelf, 1.2, 0.72, 0.42, 0.16, 20.0);
    });
}

%end

@interface CCUIContentModuleContentContainerView : UIView
@end

%hook CCUIContentModuleContentContainerView

- (void)didMoveToWindow {
    %orig;
    if (!self.window) return;
    __weak CCUIContentModuleContentContainerView *weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.12 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        CCUIContentModuleContentContainerView *strongSelf = weakSelf;
        if (!strongSelf || !strongSelf.window) return;
        LGLApplyGlassEffect(strongSelf, 1.25, 0.78, 0.45, 0.18, 22.0);
    });
}

%end
