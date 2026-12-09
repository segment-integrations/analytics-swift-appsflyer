SHELL := /usr/bin/env bash
.SHELLFLAGS := -euo pipefail -c
.DEFAULT_GOAL := help

PACKAGE_SCHEME := SegmentAppsFlyer
WORKSPACE := Example/BasicExample/BasicExample.xcworkspace
SAMPLE_SCHEME := BasicExample
SIMULATOR ?= iPhone 16 Pro
DESTINATION ?= platform=iOS Simulator,name=$(SIMULATOR)
SAMPLE_BUILD_DIR := Example/BasicExample/build
SAMPLE_APP := $(SAMPLE_BUILD_DIR)/Build/Products/Debug-iphonesimulator/BasicExample.app
SAMPLE_BUNDLE_ID := com.segment.BasicExample

.PHONY: help deps test build-ios build-tvos sample sample-run check clean

help: ## Show this help menu
	@grep -E '^[a-zA-Z0-9_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-12s\033[0m %s\n", $$1, $$2}'

deps: ## Resolve Swift package dependencies
	xcodebuild -resolvePackageDependencies -workspace $(WORKSPACE) -scheme $(SAMPLE_SCHEME)

test: ## Run unit tests on an iOS simulator (override DESTINATION to pick one)
	xcodebuild test -workspace $(WORKSPACE) -scheme $(SAMPLE_SCHEME) -destination '$(DESTINATION)' -only-testing:BasicExampleTests

build-ios: ## Build the package for the iOS simulator
	xcodebuild build -scheme $(PACKAGE_SCHEME) -destination 'generic/platform=iOS Simulator'

build-tvos: ## Build the package for the tvOS simulator
	xcodebuild build -scheme $(PACKAGE_SCHEME) -destination 'generic/platform=tvOS Simulator'

sample: ## Build the BasicExample app
	xcodebuild build -workspace $(WORKSPACE) -scheme $(SAMPLE_SCHEME) \
		-destination 'generic/platform=iOS Simulator' -derivedDataPath $(SAMPLE_BUILD_DIR) CODE_SIGNING_ALLOWED=NO

sample-run: sample ## Build via sample, then run on SIMULATOR and stream console (forwards AF_DEV_KEY, APPLE_APP_ID, SEGMENT_WRITE_KEY)
	xcrun simctl boot '$(SIMULATOR)' 2>/dev/null || true
	open -a Simulator
	xcrun simctl install '$(SIMULATOR)' $(SAMPLE_APP)
	SIMCTL_CHILD_AF_DEV_KEY="$${AF_DEV_KEY:-}" \
	SIMCTL_CHILD_APPLE_APP_ID="$${APPLE_APP_ID:-}" \
	SIMCTL_CHILD_SEGMENT_WRITE_KEY="$${SEGMENT_WRITE_KEY:-}" \
	xcrun simctl launch --console-pty --terminate-running-process '$(SIMULATOR)' $(SAMPLE_BUNDLE_ID)

check: test build-ios build-tvos sample ## Run tests, the iOS & tvOS builds, and the sample build

clean: ## Remove local build artifacts
	rm -rf .build $(SAMPLE_BUILD_DIR)
