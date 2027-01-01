APP := build/QHDSharp.app
MIN_MACOS = $(shell plutil -extract LSMinimumSystemVersion raw -o - Resources/Info.plist)
CFLAGS = -O2 -Wall -Wextra -Werror -Wno-unused-parameter -Wno-unused-function \
          -fobjc-arc -arch arm64 -mmacosx-version-min=$(MIN_MACOS) -ISources
FRAMEWORKS := -framework AppKit -framework QuartzCore -framework IOKit

.PHONY: build check test run package scores inspect

build:
	@mkdir -p "build"
	xcrun clang $(CFLAGS) Sources/main.m Sources/MotionWatch.m $(FRAMEWORKS) \
		-framework ServiceManagement -o build/QHDSharp
	@sh Scripts/bundle.sh

check: build test tools preview
	python3 docs/comparison/summarize.py > /dev/null
	python3 docs/comparison/summarize.py docs/comparison/replay-example.csv > /dev/null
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

inspect: build/Inspect
	@./build/Inspect

.PHONY: dmg notarized-dmg

dmg: check
	bash Scripts/dmg.sh adhoc

notarized-dmg: check
	bash Scripts/dmg.sh notarized

# Compile the local tools in CI without probing displays or running a GPU workload.
.PHONY: tools replay
tools: build/Inspect build/Replay

build/Inspect: Scripts/Inspect.m Sources/DisplayTarget.h Sources/Effect.h Makefile Resources/Info.plist
	@mkdir -p "build"
	@xcrun clang $(CFLAGS) Scripts/Inspect.m $(FRAMEWORKS) -o "$@"

build/Replay: Scripts/Replay.m Sources/Adaptive.h Sources/Effect.h Makefile Resources/Info.plist
	@mkdir -p "build"
	xcrun clang $(CFLAGS) Scripts/Replay.m $(FRAMEWORKS) -framework Metal -framework ImageIO -o "$@"

replay: build/Replay
	@set -e; csv=$$(mktemp build/replay.XXXXXXXX); trap 'rm -f "$$csv"' EXIT; \
		./build/Replay > "$$csv"; \
		python3 docs/comparison/summarize.py "$$csv"; \
		mv "$$csv" build/replay.csv

.PHONY: preview
preview:
	python3 Scripts/preview.py
