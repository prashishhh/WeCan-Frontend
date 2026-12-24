#!/usr/bin/env bash
# Runs every check that GitHub runs. Use before each push.
set -euo pipefail
cd "$(dirname "$0")/.."
flutter pub get --enforce-lockfile
flutter gen-l10n
dart run tool/prepare_localizations.dart
dart format lib/core/localization/generated
dart format --output=none --set-exit-if-changed .
flutter analyze --no-pub --fatal-infos
flutter test --no-pub
