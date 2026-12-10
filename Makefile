TARGET = SQLyra
SNIPPETS := $(notdir $(basename $(wildcard Snippets/*.swift)))

.PHONY: clean lint format test-linux $(SNIPPETS) run-snippets learn add-docc-plugin preview-doc

clean:
	swift package clean
	rm -rf ./build
	rm -rf ./Snippets/db.sqlite

README.md: Playgrounds/README.playground/Contents.swift
	cat $< | ./Scripts/markdown.swift > $@

# MARK: - format

lint:
	swift format lint --recursive --strict ./

format:
	swift format --recursive --in-place  ./

# MARK: - Apple Tests

build/test.xcresult:
	xcodebuild test \
		-quiet \
		-scheme $(TARGET) \
		-resultBundlePath $@ \
		-disable-concurrent-destination-testing \
		-destination 'platform=macOS' \
		-destination 'platform=iOS Simulator,name=iPhone 17'
	xcrun xccov view --files-for-target $(TARGET) --report $@

# MARK: - Linux Tests

# Apple Container or Docker
CONTAINER ?= container

test-linux:
	$(CONTAINER) run --rm -v "$(PWD):/src" -w /src swift:latest /bin/bash -c \
	"apt-get update && apt-get install -y libsqlite3-dev && swift test"

# MARK: - Snippets

$(SNIPPETS):
	swift run --quiet $@

run-snippets: $(SNIPPETS)

learn:
	SWIFTPM_ENABLE_SNIPPETS=1 swift package learn

# MARK: - DocC

add-docc-plugin:
	swift package add-dependency https://github.com/apple/swift-docc-plugin --from 1.3.0

build/docs: add-docc-plugin
	mkdir -p $@
	swift package --allow-writing-to-directory $@ \
		generate-documentation \
		--target $(TARGET) \
		--transform-for-static-hosting \
		--hosting-base-path $(TARGET) \
		--output-path $@

preview-doc: add-docc-plugin
	swift package --disable-sandbox preview-documentation --target $(TARGET)
