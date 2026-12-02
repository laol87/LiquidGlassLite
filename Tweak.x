#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

static char kLGLOverlayViewKey;
static BOOL gLGLLowPowerMode = NO;

@interface LGLRimOverlayView : UIView
@property (nonatomic, strong) CAGradientLayer *rimLayer;
@property (nonatomic, strong) CAShapeLayer *maskLayer;
@property (nonatomic, assign) CGRect lastBounds;
@property (nonatomic, assign) BOOL lastLowPower;
@end

@implementation LGLRimOverlayView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.userInteractionEnabled = NO;
        self.backgroundColor = [UIColor clearColor];
        _lastBounds = CGRectZero;
        _lastLowPower = NO;

        _rimLayer = [CAGradientLayer layer];
        _rimLayer.startPoint = CGPointMake(0.0, 0.0);
        _rimLayer.endPoint = CGPointMake(1.0, 1.0);
        _rimLayer.locations = @[@0.0, @0.38, @0.65, @1.0];

        _maskLayer = [CAShapeLayer layer];
        _maskLayer.fillColor = [UIColor clearColor].CGColor;
        _maskLayer.strokeColor = [UIColor whiteColor].CGColor;
        _rimLayer.mask = _maskLayer;

        [self.layer addSublayer:_rimLayer];
    }
    return self;
}

- (void)updateWithBounds:(CGRect)bounds
            cornerRadius:(CGFloat)radius
             borderWidth:(CGFloat)borderWidth
                topAlpha:(CGFloat)topAlpha
             bottomAlpha:(CGFloat)bottomAlpha {
    BOOL shouldHide = (gLGLLowPowerMode || UIAccessibilityIsReduceTransparencyEnabled() ||
                       CGRectIsEmpty(bounds) || CGRectIsNull(bounds) || CGRectIsInfinite(bounds) ||
                       isnan(bounds.size.width) || isnan(bounds.size.height) ||
                       bounds.size.width < 44.0 || bounds.size.height < 28.0);

    if (CGRectEqualToRect(_lastBounds, bounds) && _lastLowPower == shouldHide) {
        return;
    }

    _lastBounds = bounds;
    _lastLowPower = shouldHide;

    if (shouldHide) {
        self.hidden = YES;
        return;
    }

    self.hidden = NO;
    if (!CGRectEqualToRect(self.frame, bounds)) {
        self.frame = bounds;
    }

    [CATransaction begin];
    [CATransaction setDisableActions:YES];

    _rimLayer.frame = bounds;
    _maskLayer.frame = bounds;

    CGFloat safeRadius = radius;
    if (isnan(safeRadius) || safeRadius <= 0.0) {
        safeRadius = MIN(bounds.size.width, bounds.size.height) * 0.22;
        if (safeRadius > 28.0) safeRadius = 28.0;
    }

    CGRect insetBounds = CGRectInset(bounds, borderWidth * 0.5, borderWidth * 0.5);
    if (!CGRectIsEmpty(insetBounds) && insetBounds.size.width > 0 && insetBounds.size.height > 0) {
        UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:insetBounds
                                                        cornerRadius:MAX(0.0, safeRadius - borderWidth * 0.5)];
        _maskLayer.path = path.CGPath;
        _maskLayer.lineWidth = borderWidth;
    }

    _rimLayer.colors = @[
        (__bridge id)[UIColor colorWithWhite:1.0 alpha:topAlpha].CGColor,
        (__bridge id)[UIColor colorWithWhite:1.0 alpha:topAlpha * 0.18].CGColor,
        (__bridge id)[UIColor colorWithWhite:1.0 alpha:bottomAlpha * 0.25].CGColor,
        (__bridge id)[UIColor colorWithWhite:1.0 alpha:bottomAlpha].CGColor
    ];

    [CATransaction commit];
}

@end

@interface SBDockView : UIView
@end

static void LGLApplyToView(UIView *view, CGFloat borderWidth, CGFloat topAlpha, CGFloat bottomAlpha) {
    @try {
        if (!view || !view.window || view.hidden || view.alpha < 0.05) return;
        CGRect bounds = view.bounds;
        CGSize screenSize = [UIScreen mainScreen].bounds.size;
        if (bounds.size.width >= screenSize.width - 2.0 && bounds.size.height >= screenSize.height - 2.0) {
            return;
        }

        LGLRimOverlayView *overlay = objc_getAssociatedObject(view, &kLGLOverlayViewKey);
        if (!overlay) {
            overlay = [[LGLRimOverlayView alloc] initWithFrame:bounds];
            [view addSubview:overlay];
            objc_setAssociatedObject(view, &kLGLOverlayViewKey, overlay, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }

        [overlay updateWithBounds:bounds
                     cornerRadius:view.layer.cornerRadius
                      borderWidth:borderWidth
                         topAlpha:topAlpha
                      bottomAlpha:bottomAlpha];
    } @catch (NSException *exception) {
    }
}

%hook SBDockView

- (void)layoutSubviews {
    %orig;
    if (!self.window) return;
    for (UIView *subview in self.subviews) {
        NSString *clsName = NSStringFromClass([subview class]);
        if ([clsName containsString:@"Material"] || [clsName containsString:@"Backdrop"] || [clsName containsString:@"WallpaperEffect"]) {
            LGLApplyToView(subview, 1.35, 0.62, 0.34);
        }
    }
}

%end

%ctor {
    @autoreleasepool {
        gLGLLowPowerMode = [NSProcessInfo processInfo].isLowPowerModeEnabled;
        [[NSNotificationCenter defaultCenter] addObserverForName:NSProcessInfoPowerStateDidChangeNotification
                                                          object:nil
                                                           queue:[NSOperationQueue mainQueue]
                                                      usingBlock:^(NSNotification *note) {
            gLGLLowPowerMode = [NSProcessInfo processInfo].isLowPowerModeEnabled;
        }];
        %init;
    }
}
