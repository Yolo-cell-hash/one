# godrej_one

Godrej One - Flutter App

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Building for iOS

Needs a Mac with Xcode and Flutter 3.44 or newer. There is no Podfile: every
iOS plugin comes in through Swift Package Manager, which Flutter sets up.

Run on a simulator or a connected iPhone (for an iPhone, choose your team once
in Xcode under Runner > Signing & Capabilities):

    flutter pub get
    flutter run

Check that the release build compiles, with no certificate needed:

    flutter build ios --release --no-codesign

Make the signed Ad Hoc .ipa, written to `build/ios/ipa/`:

    flutter build ipa --release --export-method ad-hoc

The last one needs the "Apple Distribution" certificate for team 7978829VJS and
the "Godrej Home Example App - AdHoc" profile installed on that Mac. Release
builds use the bundle ID `com.gnb.godrej.one`; Debug and Profile use
`com.gnb.godrejOne`.

## Sending iOS builds to testers

The "iOS to Firebase" job builds the signed Ad Hoc app on a GitHub Mac and
sends it out through Firebase App Distribution. Start it from the repo's
Actions tab. It needs these, under Settings > Secrets and variables > Actions:

| Kind | Name | Value |
| --- | --- | --- |
| Secret | `IOS_CERTIFICATE_P12_BASE64` | Apple Distribution certificate with its private key, exported as .p12, in base64 |
| Secret | `IOS_CERTIFICATE_PASSWORD` | The password chosen when exporting the .p12 |
| Secret | `IOS_PROFILE_BASE64` | The "Godrej Home Example App - AdHoc" profile, in base64 |
| Secret | `FIREBASE_SERVICE_ACCOUNT_JSON` | Key file of a service account with the Firebase App Distribution Admin role |
| Variable | `FIREBASE_IOS_APP_ID` | App ID of the Firebase iOS app `com.gnb.godrej.one` |
| Variable | `FIREBASE_TESTER_GROUP` | Alias of the tester group |

On a Mac, `base64 -i FILE | pbcopy` copies a file in base64. Never commit these
files: the repo is public.

A tester's iPhone must be registered in the Apple account and included in the
profile. After adding one, update `IOS_PROFILE_BASE64` and run the job again.
