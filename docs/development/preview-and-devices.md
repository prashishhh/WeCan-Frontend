# Browser preview and physical iPhone

Use the local browser preview for everyday layouts, themes, navigation and interactions. Use the physical iPhone for native behavior. No iOS simulator or additional feature implementation is required by this workflow.

## SDK and initial preparation

Use Flutter 3.50.1 stable / Dart 3.14.0 as described in the README. For this session only, the SDK/cache are temporary:

```sh
export PATH="/tmp/we_can_flutter_sdk/bin:$PATH"
export PUB_CACHE=/tmp/we_can_pub_cache
flutter pub get --enforce-lockfile
flutter gen-l10n
dart run tool/prepare_localizations.dart
dart format lib/core/localization/generated
```

A source-based sparse Flutter SDK also needs `engine/src/flutter/txt/third_party/fonts` for web's built-in fallback font; the session SDK and CI checkout include this path. A standard complete SDK includes it already. No custom font or brand assets are added to this app.

## Static browser preview — lowest ongoing laptop load

```sh
flutter build web --release --no-pub --no-web-resources-cdn --dart-define-from-file=config/development.example.json
python3 -m http.server 7357 --bind 127.0.0.1 --directory build/web
```

Visit [the local preview](http://127.0.0.1:7357). Compilation briefly uses CPU/memory; once complete, only the browser and a small static HTTP server remain. The server binds only to this Mac and does not expose the app on the LAN or public internet. Flutter rendering resources are bundled instead of relying on the Flutter resources CDN.

Keep the server terminal open. Rebuild and refresh after source/configuration changes. Ctrl+C stops the server. If the port is occupied, stop the earlier preview server or choose another port.

Use browser responsive-device mode to inspect narrow and wide layouts; it does not emulate native iOS permissions, signing, keyboards or plugin behavior. The same foundation widgets, router, localization and themes run here. There is no backend, account data, PWA installation setup or web deployment.

## Editing with hot reload

Stop the static server, then run:

```sh
flutter run -d chrome --web-port=7357 --dart-define-from-file=config/development.example.json
```

This retains a Flutter debug compiler for hot reload and uses more resources than serving a completed build. Press `q` to stop it when finished. Do not boot an iOS simulator for browser work.

## Physical iPhone

1. Connect the iPhone by USB, unlock it, and accept **Trust This Computer** on the phone.
2. In Xcode 27, open **Xcode → Open Developer Tool → Device Hub**, select the physical iPhone and complete development pairing. Trusting USB access alone is not always sufficient. The connected phone was paired successfully during the 23 November setup.
3. On the phone, turn on **Settings → Privacy & Security → Developer Mode**, restart it and confirm **Turn On**. The setting may appear only after development pairing. Developer Mode was disabled at the initial readiness check.
4. Open `ios/Runner.xcworkspace` in Xcode. Add your Apple Account under **Xcode → Settings → Accounts** if needed. In **Runner target → Signing & Capabilities**, enable automatic signing and choose your own **Personal Team** or approved development team. A free personal development account can be used for testing. This requires the owner's account interaction; no team or credentials are fabricated by this project.
5. Keep the documented development bundle identifier unless Xcode requires an available unique development identifier. Any replacement must be owner-selected; this does not approve a production identifier. Do not commit personal signing keys or provisioning profiles.
6. Select the connected iPhone as the run destination and finish any preparation/trust prompts in Xcode. Trust the developer certificate in the phone's **Settings → General → VPN & Device Management** if requested. Complete macOS Keychain prompts yourself.
7. Run:

```sh
flutter devices
flutter run -d <iphone-device-id> --dart-define-from-file=config/development.example.json
```

Use the physical phone's identifier, not the iPhone Duo simulator identifier. There were zero development signing identities at the initial setup check, so native installation cannot be claimed until the owner completes signing and an actual device run succeeds. No production signing or store publication is configured.

## Reference

- [Flutter web runner](https://docs.flutter.dev/platform-integration/web/building)
- [Flutter physical iOS device setup](https://docs.flutter.dev/platform-integration/ios/setup)
- [Apple Device Hub](https://developer.apple.com/documentation/xcode/managing-your-simulated-and-physical-devices-in-device-hub)
