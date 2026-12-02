#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

static char kLGLRimLayerKey;

@interface SBDockView : UIView
@end

static void LGLApplyGlassRim(UIView *targetView) {
    if (!targetView || !targetView.window) return;
    if ([NSProcessInfo processInfo].isLowPowerModeEnabled || UIAccessibilityIsReduceTransparencyEnabled()) {
        CALayer *existing = objc_getAssociatedObject(targetView, &kLGLRimLayerKey);
        existing.hidden = YES;
        return;
    }

    CGRect bounds = targetView.bounds;
    if (CGRectIsEmpty(bounds) || bounds.size.width < 44.0 || bounds.size.height < 28.0) return;

    CAGradientLayer *rimLayer = objc_getAssociatedObject(targetView, &kLGLRimLayerKey);
    if (!rimLayer) {
        rimLayer = [CAGradientLayer layer];
        rimLayer.startPoint = CGPointMake(0.0, 0.0);
        rimLayer.endPoint = CGPointMake(1.0, 1.0);
        rimLayer.locations = @[@0.0, @0.38, @0.65, @1.0];
        rimLayer.colors = @[
            (__bridge id)[UIColor colorWithWhite:1.0 alpha:0.62].CGColor,
            (__bridge id)[UIColor colorWithWhite:1.0 alpha:0.12].CGColor,
            (__bridge id)[UIColor colorWithWhite:1.0 alpha:0.08].CGColor,
            (__bridge id)[UIColor colorWithWhite:1.0 alpha:0.34].CGColor
        ];

        CAShapeLayer *maskLayer = [CAShapeLayer layer];
        maskLayer.fillColor = [UIColor clearColor].CGColor;
        maskLayer.strokeColor = [UIColor whiteColor].CGColor;
        maskLayer.lineWidth = 1.35;
        rimLayer.mask = maskLayer;

        [targetView.layer addSublayer:rimLayer];
        objc_setAssociatedObject(targetView, &kLGLRimLayerKey, rimLayer, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    rimLayer.hidden = NO;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    rimLayer.frame = bounds;
    CAShapeLayer *maskLayer = (CAShapeLayer *)rimLayer.mask;
    maskLayer.frame = bounds;
    CGFloat radius = targetView.layer.cornerRadius > 0 ? targetView.layer.cornerRadius : 28.0;
    CGRect insetBounds = CGRectInset(bounds, 0.675, 0.675);
    maskLayer.path = [UIBezierPath bezierPathWithRoundedRect:insetBounds cornerRadius:MAX(0.0, radius - 0.675)].CGPath;
    [CATransaction commit];
}

%hook SBDockView

- (void)didMoveToWindow {
    %orig;
    if (!self.window) return;
    __weak SBDockView *weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        SBDockView *strongSelf = weakSelf;
        if (!strongSelf || !strongSelf.window) return;
        for (UIView *subview in strongSelf.subviews) {
            NSString *clsName = NSStringFromClass([subview class]);
            if ([clsName containsString:@"Material"] || [clsName containsString:@"Backdrop"] || [clsName containsString:@"WallpaperEffect"]) {
                LGLApplyGlassRim(subview);
            }
        }
    });
}

%end
