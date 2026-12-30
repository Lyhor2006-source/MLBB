ARCHS = arm64
TARGET := iphone:clang:latest:14.0
INSTALL_TARGET_PROCESSES = legendsiosp

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = PoseidonMod

PoseidonMod_FILES = \
	TweakMain.mm \
	core/Il2CppBridge.mm \
	core/AntiCheatBypass.mm \
	renderer/ZGPUView.mm \
	ui/OverlayWindow.mm \
	ui/OverlayControls.mm \
	ui/OverlayMenuPanel.mm \
	ui/OverlayRootView.mm \
	features/GameFeatures.mm \
	features/ZSkinBrowser.mm

PoseidonMod_CCFLAGS = -std=c++17 -O2 -Wall -Wno-unused-function -Wno-deprecated-declarations -Wno-unused-private-field -I$(CURDIR)/include -I$(CURDIR)/ui -I$(CURDIR)/renderer -I$(CURDIR)/features
PoseidonMod_OBJCFLAGS = -fobjc-arc -Wno-deprecated-declarations -I$(CURDIR)/include -I$(CURDIR)/ui -I$(CURDIR)/renderer -I$(CURDIR)/features
PoseidonMod_OBJCCFLAGS = -std=c++17 -fobjc-arc -O2 -Wno-unused-function -Wno-deprecated-declarations -Wno-unused-private-field -I$(CURDIR)/include -I$(CURDIR)/ui -I$(CURDIR)/renderer -I$(CURDIR)/features
PoseidonMod_FRAMEWORKS = UIKit Foundation CoreGraphics QuartzCore Metal Security
PoseidonMod_LIBRARIES = objc

include $(THEOS_MAKE_PATH)/tweak.mk
