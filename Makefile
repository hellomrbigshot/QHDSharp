APP := build/QHDSharp.app
CFLAGS := -O2 -Wall -Wextra -Werror -Wno-unused-parameter -Wno-unused-function \
          -fobjc-arc -arch arm64 -mmacosx-version-min=27.0 -ISources
FRAMEWORKS := -framework AppKit -framework QuartzCore -framework IOKit

.PHONY: build check test run package scores inspect

build:
	@mkdir -p "build"
	xcrun clang $(CFLAGS) Sources/main.m Sources/MotionWatch.m $(FRAMEWORKS) \
		-framework ServiceManagement -o build/QHDSharp
	@sh Scripts/bundle.sh

check: build test
	codesign --verify --strict --verbose=2 "$(APP)"

test:
	@mkdir -p "build"
	plutil -lint Resources/Info.plist Resources/*.lproj/Localizable.strings
	xcrun clang $(CFLAGS) Tests/PolicyTests.m $(FRAMEWORKS) -o build/PolicyTests
	./build/PolicyTests

run: build
	open "$(APP)"

package: check
	ditto -c -k --keepParent --noextattr --noqtn "$(APP)" build/QHDSharp-macOS-arm64.zip

scores:
	@mkdir -p "build"
	xcrun swiftc -O docs/comparison/score.swift -o build/Score
	cd docs/comparison && ../../build/Score sources/base.png sources/legacy.png sources/final.png

inspect:
	@mkdir -p "build"
	@xcrun clang $(CFLAGS) Scripts/Inspect.m $(FRAMEWORKS) -o build/Inspect
	@./build/Inspect

.PHONY: dmg notarized-dmg

dmg: check
	bash Scripts/dmg.sh adhoc

notarized-dmg: check
	bash Scripts/dmg.sh notarized
