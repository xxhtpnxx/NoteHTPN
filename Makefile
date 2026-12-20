TARGET := iphone:clang:latest:15.0
ARCHS = arm64
THEOS_PACKAGE_SCHEME ?= rootless
INSTALL_TARGET_PROCESSES = NoteHTPN

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = NoteHTPN

NoteHTPN_FILES = main.m NHAppDelegate.m $(wildcard Sources/*.m)
NoteHTPN_CFLAGS = -fobjc-arc -Wno-deprecated-declarations
NoteHTPN_FRAMEWORKS = UIKit
NoteHTPN_LIBRARIES = z
NoteHTPN_CODESIGN_FLAGS = -Sentitlements.plist

include $(THEOS_MAKE_PATH)/application.mk
