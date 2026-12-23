.PHONY: benchmark help build test test-pty release-check coverage docc test-tooling lint format demo check linux-shell linux-build linux-test linux-ci

MINIMUM_LINE_COVERAGE ?= 90

help:
	@printf '%s\n' \
	  'Available targets:' \
	  '  make benchmark    Measure menu and table performance in release mode' \
	  '  make build        Build with warnings as errors' \
	  '  make test         Run the unit tests with warnings as errors' \
	  '  make test-pty     Drive the demo through a real pseudo-terminal' \
	  '  make release-check Run withSpinner scenarios from an optimized (-c release) build' \
	  '  make coverage     Run tests with coverage and enforce the Swift line minimum' \
	  '  make docc         Build the DocC site into docs/ with warnings as errors' \
	  '  make lint         Run swift-format lint --strict' \
	  '  make format       Run swift-format in place' \
	  '  make demo         Run the component tour' \
	  '  make check        Run the local gates that mirror CI' \
	  '  make linux-shell  Open the pinned Swift Linux Docker shell' \
	  '  make linux-build  Run the Linux Docker build with warnings as errors' \
	  '  make linux-test   Run the Linux Docker tests with warnings as errors' \
	  '  make linux-ci     Run the Linux Docker build + test flow'

benchmark:
	@swift run -c release -Xswiftc -warnings-as-errors swifty-terminal-benchmark $(if $(BASELINE),"$(BASELINE)")

build:
	swift build -Xswiftc -warnings-as-errors

test:
	swift test -Xswiftc -warnings-as-errors

test-pty: build
	python3 -I Scripts/test-pty.py

release-check:
	swift run -c release -Xswiftc -warnings-as-errors swifty-terminal-release-check

coverage:
	swift test --enable-code-coverage -Xswiftc -warnings-as-errors
	python3 -I Scripts/check-coverage.py "$$(swift test --enable-code-coverage --show-codecov-path)" "$(CURDIR)" "$(MINIMUM_LINE_COVERAGE)"

test-tooling:
	python3 -I Scripts/test-tooling.py

docc: test-tooling
	python3 -I Scripts/check-documentation.py
	swift package --allow-writing-to-directory docs generate-documentation \
	  --target SwiftyTerminal --target SwiftyTerminalLineEditor --target SwiftyTerminalTesting \
	  --enable-experimental-combined-documentation --warnings-as-errors \
	  --output-path docs --transform-for-static-hosting --hosting-base-path SwiftyTerminal
	Scripts/docc-root-redirect.sh docs

lint:
	swift-format lint --strict --recursive Sources Tests Package.swift

format:
	swift-format format --in-place --recursive Sources Tests Package.swift

demo:
	swift run swifty-terminal-demo

check: lint coverage test-pty release-check docc linux-ci

linux-shell:
	Scripts/linux-shell.sh

linux-build:
	Scripts/linux-build.sh

linux-test:
	Scripts/linux-test.sh

linux-ci:
	Scripts/linux-ci.sh
