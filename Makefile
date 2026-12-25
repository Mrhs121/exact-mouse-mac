APP_NAME := ExactMouse
BUILD_DIR := build
APP_BUNDLE := $(BUILD_DIR)/$(APP_NAME).app
ICONSET_DIR := $(BUILD_DIR)/AppIcon.iconset
ICNS_PATH := $(BUILD_DIR)/AppIcon.icns

.PHONY: all build test app universal install clean

all: app

build:
	swift build -c release

test:
	swift test

$(ICNS_PATH): Scripts/generate_icon.swift
	@mkdir -p $(BUILD_DIR)
	@rm -rf $(ICONSET_DIR)
	swift Scripts/generate_icon.swift $(ICONSET_DIR)
	iconutil -c icns $(ICONSET_DIR) -o $(ICNS_PATH)
	@rm -rf $(ICONSET_DIR)

app: build $(ICNS_PATH)
	@rm -rf $(APP_BUNDLE)
	@mkdir -p $(APP_BUNDLE)/Contents/MacOS $(APP_BUNDLE)/Contents/Resources
	cp $$(swift build -c release --show-bin-path)/$(APP_NAME) $(APP_BUNDLE)/Contents/MacOS/$(APP_NAME)
	cp Resources/Info.plist $(APP_BUNDLE)/Contents/Info.plist
	cp $(ICNS_PATH) $(APP_BUNDLE)/Contents/Resources/AppIcon.icns
	codesign --force --deep --sign - $(APP_BUNDLE)
	@echo "Built $(APP_BUNDLE)"

universal: $(ICNS_PATH)
	swift build -c release --arch arm64 --arch x86_64
	@rm -rf $(APP_BUNDLE)
	@mkdir -p $(APP_BUNDLE)/Contents/MacOS $(APP_BUNDLE)/Contents/Resources
	cp .build/apple/Products/Release/$(APP_NAME) $(APP_BUNDLE)/Contents/MacOS/$(APP_NAME)
	cp Resources/Info.plist $(APP_BUNDLE)/Contents/Info.plist
	cp $(ICNS_PATH) $(APP_BUNDLE)/Contents/Resources/AppIcon.icns
	codesign --force --deep --sign - $(APP_BUNDLE)
	@echo "Built universal $(APP_BUNDLE)"

install: app
	rm -rf /Applications/$(APP_NAME).app
	cp -R $(APP_BUNDLE) /Applications/$(APP_NAME).app
	@echo "Installed to /Applications/$(APP_NAME).app"

clean:
	rm -rf $(BUILD_DIR) .build
