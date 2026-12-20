# EPR QuickLook

Quick Look extensions for macOS that preview electron paramagnetic resonance (EPR) spectra stored in the Bruker BES3T format (`.DSC` + `.DTA`) directly in Finder.

Select a spectrum file in Finder and press Space to see the spectrum and the main acquisition parameters, without starting any processing software. In the Icons view, Finder shows a miniature of the spectrum instead of a generic file icon.

![Quick Look preview of an EPR spectrum: plot with field and intensity axes and a table of acquisition parameters](Screenshots/preview-en.png)

*Preview of a synthetic spectrum in English.*

## Features

- Preview of `.DTA` and `.DSC` files: spectrum plot with the magnetic field and intensity axes, and the acquisition parameters (title, date, microwave frequency and power, modulation amplitude, number of scans, field sweep, sample, comment).
- If the other file of the pair cannot be read, a `.DTA` shows the line shape alone and a `.DSC` shows the parameters alone.
- Finder thumbnails for spectrum files.
- Clear error messages for damaged or unsupported files.
- Ukrainian and English user interface: Ukrainian when it comes before English in the system language list, English otherwise. Numbers and dates follow the interface language (English dates in ISO 8601 form).
- Light and dark appearance.

Supported data: one-dimensional, real-valued BES3T datasets with a linear field axis (64-bit floats, big-endian), as written by Bruker Xenon.

## Requirements

- macOS 14 Sonoma or later, Apple Silicon.
- Xcode 16 or later to build.
- An Apple ID added in Xcode (a free Personal Team is enough) to sign the extensions.

## Build

1. Clone the repository.
2. Create `Config/Local.xcconfig` with your signing team ID:

   ```text
   DEVELOPMENT_TEAM = ABCDE12345
   ```

   The team ID is shown in Xcode under Settings → Accounts. Alternatively, open the project in Xcode and pick the team under Signing & Capabilities for each target.
3. Optionally change `BUNDLE_ID_PREFIX` in `Config/Project.xcconfig`.
4. Build:

   ```sh
   xcodebuild -project EPRQuickLook.xcodeproj -scheme EPRQuickLook \
     -configuration Release -derivedDataPath build -allowProvisioningUpdates build
   ```

   The app is written to `build/Build/Products/Release/EPRQuickLook.app`.

## Install

1. Copy `EPRQuickLook.app` to `/Applications` or `~/Applications`. Keep a single copy: the system may pick up extensions from any registered copy.
2. Launch the app once; it registers the extensions and can then be closed.
3. Check that the extensions are registered and enabled (a leading `+`):

   ```sh
   pluginkit -m -v -p com.apple.quicklook.preview   | grep EPRQuickLook
   pluginkit -m -v -p com.apple.quicklook.thumbnail | grep EPRQuickLook
   ```

   If they are not enabled, turn them on in System Settings in the Quick Look extensions list, or run:

   ```sh
   pluginkit -e use -i <bundle prefix>.EPRQuickLook.Preview
   pluginkit -e use -i <bundle prefix>.EPRQuickLook.Thumbnail
   ```

4. Reset the Quick Look caches and relaunch Finder:

   ```sh
   qlmanage -r && qlmanage -r cache && killall Finder
   ```

## Troubleshooting

- Preview a file from Terminal: `qlmanage -p <file>`.
- Logs of the extensions:

  ```sh
  /usr/bin/log stream --predicate 'process == "EPRPreview" OR process == "EPRThumbnail"'
  ```

- After rebuilding, run `qlmanage -r` and `qlmanage -r cache` so that Quick Look and Finder drop the old previews and thumbnails.
- The extensions are sandboxed with read-only access to the home folder, which lets them open the other file of a BES3T pair. Files outside the home folder (for example, on external drives) are shown in the reduced mode.
- In Documents, Desktop and Downloads, macOS does not let the thumbnail extension read the other file of a pair: these folders are protected, and Quick Look thumbnail extensions cannot ask for access. A `.DSC` there shows a generic icon; `.DTA` thumbnails and all previews work.

## Project layout

- `EPRKit/`: Swift package with the BES3T reader, shared by both extensions, and its unit tests.
- `App/`: container app with the file type declarations and a short guide.
- `PreviewExtension/`: Quick Look preview extension (SwiftUI, Swift Charts).
- `ThumbnailExtension/`: Quick Look thumbnail extension.
- `Config/`: build settings.

## Tests

```sh
cd EPRKit && swift test
```

The tests create synthetic files at run time. To also check a local collection of spectra, point `EPR_SPECTRA_DIR` at it:

```sh
EPR_SPECTRA_DIR=/path/to/spectra swift test --filter RealDataTests
```

## License

© 2026 A. V. Uriadov, D. V. Savchenko  
Distributed under the [MIT License](LICENSE).
