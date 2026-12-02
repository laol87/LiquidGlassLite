THEOS_PACKAGE_SCHEME = rootless
TARGET := iphone:clang:latest:15.0
ARCHS = arm64 arm64e
FINALPACKAGE = 1

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = LiquidGlassLite

LiquidGlassLite_FILES = Tweak.x
LiquidGlassLite_CFLAGS = -fobjc-arc -Wno-deprecated-declarations
LiquidGlassLite_FRAMEWORKS = UIKit QuartzCore CoreGraphics

include $(THEOS_MAKE_PATH)/tweak.mk
