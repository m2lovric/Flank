.PHONY: build test app install run previews clean

APP_BUNDLE := build/Flank.app
INSTALL_DIR := /Applications

build:
	swift build

test:
	swift test

app:
	./scripts/build-app.sh

install: app
	rm -rf "$(INSTALL_DIR)/Flank.app"
	cp -R "$(APP_BUNDLE)" "$(INSTALL_DIR)/Flank.app"
	@echo "Installed Flank.app to $(INSTALL_DIR)/Flank.app"

run: app
	open "$(APP_BUNDLE)"

previews: build
	.build/debug/Flank --render-previews docs/images

clean:
	rm -rf .build build
