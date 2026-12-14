# AyudaPY iOS

This is the mobile version of AyudaPY.org, an awesome platform to "help people help people" by Marcelo Elizeche Landó.

![AyudaPY for iOS](/images/ayudaPYiOS01.png)

#### About AyudaPY.org

- Web site https://ayudapy.org
- Platform repo https://github.com/melizeche/ayudapy
- Author: Marcelo Elizeche Landó https://github.com/melizeche
- Download this APP on the APP STORE: https://apps.apple.com/us/app/ayudapy/id1508566089?ls=1

## Running locally

1. Install Xcode with the iOS SDK and CocoaPods (`brew install cocoapods`).
2. From this repository's root, run `pod install`.
3. Open `AyudaPY.xcworkspace` (not `AyudaPY.xcodeproj`).
4. Select the **AyudaPY** scheme and an iPhone simulator, then press **Command-R**.
   If none is available, install an iOS simulator runtime from **Xcode > Settings > Components**
   and create an iPhone simulator in **Window > Devices and Simulators**.
   “Any iOS Simulator Device” is a build destination only; it cannot launch the app.
5. Allow location access. In Simulator, use **Features > Location > Custom Location**
   to test in Paraguay (for example, latitude `-25.2637`, longitude `-57.5759`).

The minimum deployment target is iOS 15.0. Dependencies are pinned in `Podfile` and
`Podfile.lock`; use `pod install` to reproduce the resolved versions.

### Running on an iPhone

Add your Apple account in Xcode settings, then select your development team under
**AyudaPY > Signing & Capabilities**. Change the bundle identifier to one available
to your team if needed, select your connected iPhone, and press **Command-R**.
The repository's original signing team is not required for simulator builds.

### Service configuration

- **Google Maps:** `AyudaPY/System/AppDelegate.swift` initializes the Maps SDK with
  the existing project API key. To use your own Google Cloud project, replace it
  with a key for the Maps SDK for iOS, enable billing and the SDK, and match its
  iOS bundle identifier restriction to your app. Map tiles require a valid key.
- **Firebase Analytics (optional):** local builds skip Firebase initialization when
  `GoogleService-Info.plist` is absent. To enable Analytics, download your Firebase
  app's configuration to `AyudaPY/GoogleService-Info.plist` and include it in the
  AyudaPY target's **Build Phases > Copy Bundle Resources**. The file is gitignored.
- **Backend:** live help requests and reverse geocoding use `ayudapy.org` and
  `geo.cabu.dev`. Their availability is separate from compiling and launching the app.

## Contributing

1. Fork it!
2. Create your feature branch: `git checkout -b my-new-feature`
3. Commit your changes: `git commit -am 'Add some feature'`
4. Push to the branch: `git push origin my-new-feature`
5. Add your name and git account to the Contributors section in this `Readme.MD` 
6. Submit a pull request to `dev` branch

## Author

- Victor Corvalan https://github.com/pescode

## Contributors

- This section is empty, cold and lonely

## TODO

- Add "Donation Centers"

## License

This project is licensed under the terms of the GNU General Public License v3.0 - see the [LICENSE](LICENSE) file for details
