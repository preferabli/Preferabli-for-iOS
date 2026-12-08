# Preferabli Data SDK for iOS

The Swift data SDK used by Tastefuli iOS. The active Swift package supports **iOS 18.0 and later**
and declares Swift tools version **6.0**. It provides API access, session management, SwiftData
models and persistence, preference profiles, search, reservations, and SDK analytics.

## Source layout and setup

- `Package.swift`: the active Swift Package Manager definition; package name `Preferabli`, library product `PreferabliDataSDK`.
- `PreferabliDataSDK/tools/Preferabli.swift`: public SDK entry point.
- `PreferabliDataSDK/models/`: SwiftData models, API DTOs, and supporting values.
- `PreferabliDataSDK/tools/`: networking, storage, loaders, session bootstrap, and profile helpers.
- `PreferabliDataSDK/assets/` and `PreferabliDataSDK/tools/PreferabliConfig.plist`: packaged resources.
- `PreferabliDataSDKDemo/`: older UIKit integration examples and a demo Xcode project.

Use Xcode with Swift 6 support. Open the repository as a Swift package or add its root directory
as a local package dependency in an iOS app, then link the `PreferabliDataSDK` product.
The package depends on Alamofire and Mixpanel; Swift Package Manager resolves those dependencies.
Tastefuli itself uses Xcode 26-era project settings and an iOS SDK 26 framework reference.

For a simulator compile check, run from this repository:

```sh
xcodebuild -scheme PreferabliDataSDK \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build/DerivedData \
  CODE_SIGNING_ALLOWED=NO build
```

Use an iOS destination: this package imports UIKit and is not a macOS command-line library.
Build outputs in the command above stay under the ignored `build/` directory.

## Tastefuli integration

Keep this checkout beside `tastefuli-ios`. Its Xcode project references `../Preferabli-for-iOS`
as a local Swift package, so both development and release builds consume the actual SDK source
in this checkout rather than a pinned remote tag.

Initialize on the main actor before accessing `Preferabli.main`:

```swift
Preferabli.initialize(
    client_interface: "YOUR_CLIENT_INTERFACE",
    integration_id: YOUR_INTEGRATION_ID,
    logging_enabled: false
)
```

Obtain the integration values from Preferabli. Tastefuli supplies its client interface through
its target's Info.plist and uses integration ID `-1`. See the sibling app's
`Tastefuli/tools/app/TastefuliApp.swift` for initialization and
`Tastefuli/tools/app/AppDataEnvironment.swift` for storage setup and session bootstrap.
Initialization alone does not replace the app's asynchronous startup sequence.

The SDK's logging flag defaults to `false`; Tastefuli enables it only in debug builds.
The demo contains placeholder initialization values and older API examples. Its checked-in
project does not currently declare an SDK package dependency, so it needs integration setup
and API review before use as a runnable sample.

## Versioning and releases

The checked-in version metadata currently differs between distribution paths:

- `PreferabliDataSDK.podspec`: `1.0.0`.
- Older framework Xcode target: marketing version `3.1.1`, build `424`.
- Demo Xcode target: marketing version `1.0.0`, build `2`.

The local Swift package has no independent release version in `Package.swift`. Record the SDK
commit ID with every Tastefuli release, together with the app commit ID. Changing the podspec
or older framework version does not change which SDK revision Tastefuli builds.

The older framework project retains CocoaPods build phases, and the podspec uses nested source
paths that differ from the current package layout. Treat Swift Package Manager as the current
Tastefuli integration path; validate and reconcile the older metadata and paths before publishing
through CocoaPods or distributing the framework target.

Persistence is implemented in `tools/storage/Storage.swift` and `PushStorage.swift`. The main
SwiftData container currently uses no explicit migration plan; SDK startup also tracks the
consuming app's build number and invokes database-upgrade handling when that number increases.
That handling switches to a fresh store and schedules the old store for cleanup; Tastefuli then
refreshes authenticated user data from the API. Review pending local data before changing models
or release build numbers. Android's Room schema versions do not apply to this SDK.

Generated builds, Swift package build caches, user-specific IDE state, IPAs, and dSYMs are ignored.
Keep signing credentials and release artifacts outside the source repository.
