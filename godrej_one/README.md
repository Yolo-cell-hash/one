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
