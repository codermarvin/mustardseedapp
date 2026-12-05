.PHONY: help clean get refresh upgrade lint format test gen watch l10n i18n l18n translations build_apk_staging build_apk_prod build_appbundle_staging build_appbundle_prod build_ios_staging build_ios_prod build_ipa_staging build_ipa_prod apk appbundle ios ipa deploy_functions deploy_rules icons splash functions indexes rules

# Default target
help:
	@echo "Usage: make [target]"
	@echo ""
	@echo "Setup & Environment:"
	@echo "  clean                    Run flutter clean"
	@echo "  get                      Run flutter pub get"
	@echo "  refresh                  Clean build artifacts and reinstall pods"
	@echo "  upgrade                  Run flutter pub upgrade"
	@echo ""
	@echo "Development:"
	@echo "  lint                     Run flutter analyze"
	@echo "  format                   Run dart format ."
	@echo "  test                     Run flutter test"
	@echo ""
	@echo "Code Generation:"
	@echo "  gen                      Run build_runner build"
	@echo "  watch                    Run build_runner watch"
	@echo "  l10n                     Run translation injections and flutter gen-l10n"
	@echo "  translations             Alias for l10n"
	@echo ""
	@echo "Builds (Staging & Production):"
	@echo "  build_apk_staging        Build staging APK"
	@echo "  build_apk_prod           Build release production APK"
	@echo "  build_appbundle_staging  Build staging AppBundle"
	@echo "  build_appbundle_prod     Build release production AppBundle (Google Play)"
	@echo "  build_ios_staging        Build staging iOS"
	@echo "  build_ios_prod           Build release production iOS"
	@echo "  build_ipa_staging        Build staging IPA"
	@echo "  build_ipa_prod           Build release production IPA (App Store)"
	@echo "  apk                      Alias for build_apk_prod"
	@echo "  appbundle                Alias for build_appbundle_prod"
	@echo "  ios                      Alias for build_ios_prod"
	@echo "  ipa                      Alias for build_ipa_prod"
	@echo ""
	@echo "Firebase:"
	@echo "  deploy_functions   Deploy Firebase functions"
	@echo "  deploy_rules       Deploy Firestore/Storage rules"
	@echo ""
	@echo "Utilities:"
	@echo "  icons              Generate launcher icons"
	@echo "  splash             Generate native splash screen"

# Setup & Environment
clean:
	flutter clean

get:
	flutter pub get

refresh:
	flutter clean
	rm -rf pubspec.lock ios/Pods ios/Podfile.lock
	flutter pub get
	cd ios && pod deintegrate && pod repo update && pod install --verbose && cd ..

upgrade:
	flutter pub upgrade

# Development
lint:
	flutter analyze

format:
	dart format .

test:
	flutter test

# Code Generation
gen:
	dart run build_runner build --delete-conflicting-outputs

watch:
	dart run build_runner watch --delete-conflicting-outputs

l10n:
	python3 inject_activity_log_actions.py
	python3 inject_activity_log_filters.py
	python3 inject_more_activity_log.py
	python3 inject_social_strings.py
	flutter gen-l10n

i18n: l10n
l18n: l10n
translations: l10n

# Builds
apk:
	flutter build apk --target lib/main.dart --release

appbundle:
	flutter build appbundle --target lib/main.dart --release

ios:
	flutter build ios --target lib/main.dart --release

ipa:
	flutter build ipa --target lib/main.dart --release

# Firebase
functions:
	firebase deploy --only functions

indexes:
	firebase deploy --only firestore:indexes

rules:
	firebase deploy --only firestore:rules,storage

# Utilities
icons:
	dart run flutter_launcher_icons:main

splash:
	dart run flutter_native_splash:create
