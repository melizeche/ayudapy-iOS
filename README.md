# AyudaPY iOS

The iOS app for [AyudaPY.org](https://ayudapy.org), a platform to "help people help people" by Marcelo Elizeche Landó.

This repository, [melizeche/ayudapy-iOS](https://github.com/melizeche/ayudapy-iOS),
is a fork of [pescode/AyudaPY-iOS](https://github.com/pescode/AyudaPY-iOS), originally
created by Victor Corvalan. This fork updates local build support and adds donation
center discovery alongside help requests.

## What's included in this fork

- Donation centers in the visible map area, shown with purple gift markers alongside help requests.
- A donation center details sheet with address, accepted donations, opening hours, and contact information when available.
- Contact actions for calls, SMS, and WhatsApp, plus directions in Apple Maps and links to more information.
- OpenStreetMap map tiles with no third-party dependencies.
- An iOS 15 deployment target and setup instructions for simulators and devices.

![AyudaPY for iOS](/images/ayudaPYiOS01.png)

#### About AyudaPY.org

- Web site https://ayudapy.org
- Platform repo https://github.com/melizeche/ayudapy
- Author: Marcelo Elizeche Landó https://github.com/melizeche
- Original app's App Store link: https://apps.apple.com/us/app/ayudapy/id1508566089?ls=1 (this listing does not establish a release of this fork).

## Running locally

1. Install Xcode with the iOS SDK.
2. Open `AyudaPY.xcodeproj`.
3. Select the **AyudaPY** scheme and an iPhone simulator, then press **Command-R**.
   If none is available, install an iOS simulator runtime from **Xcode > Settings > Components**
   and create an iPhone simulator in **Window > Devices and Simulators**.
   “Any iOS Simulator Device” is a build destination only; it cannot launch the app.
4. Allow location access. In Simulator, use **Features > Location > Custom Location**
   to test in Paraguay (for example, latitude `-25.2637`, longitude `-57.5759`).

The minimum deployment target is iOS 15.0. The app has no third-party dependencies.

### Running on an iPhone

Add your Apple account in Xcode settings, then select your development team under
**AyudaPY > Signing & Capabilities**. Change the bundle identifier to one available
to your team if needed, select your connected iPhone, and press **Command-R**.
The repository's original signing team is not required for simulator builds.

### Service configuration

- **Map tiles:** the map uses the public OpenStreetMap tile server, which requires
  no API key. Follow its [tile usage policy](https://operations.osmfoundation.org/policies/tiles/).
- **Backend:** live help requests and donation centers use `ayudapy.org`; reverse
  geocoding uses `geo.cabu.dev`. Their availability is separate from compiling and
  launching the app.

## Contributing

1. Fork [this repository](https://github.com/melizeche/ayudapy-iOS).
2. Create your feature branch: `git checkout -b my-new-feature`
3. Stage the files you changed with `git add <files>`, then commit: `git commit -m 'Add some feature'`
4. Push to the branch: `git push origin my-new-feature`
5. Submit a pull request to this fork's default branch, describing your changes and how you tested them.

## Credits

- Original iOS app: [Victor Corvalan](https://github.com/pescode).
- AyudaPY platform and this fork: [Marcelo Elizeche Landó](https://github.com/melizeche).

## License

The repository includes the GNU Lesser General Public License v3.0 in [LICENSE](LICENSE).
