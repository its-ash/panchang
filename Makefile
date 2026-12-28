STORE_ID := panchang
.PHONY: run build clean test legacy-asset

run:
	flutter pub get && flutter run

build:
	flutter pub get && flutter build apk --release --target-platform android-arm64

test:
	flutter analyze && flutter test

clean:
	flutter clean
	rm -rf dist

# deploy, release, bump, store-check, store-meta, version
EXTRA_ASSETS := dist/almanac.apk
RELEASE_DEPS := legacy-asset

legacy-asset:
	@mkdir -p dist && cp "$(APK)" dist/almanac.apk

include store.mk
