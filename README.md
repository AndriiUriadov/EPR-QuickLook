# EPR QuickLook

Quick Look extensions for macOS that preview electron paramagnetic resonance (EPR) spectra stored in the Bruker BES3T format (`.DSC` + `.DTA`) directly in Finder.

Select a spectrum file in Finder and press Space to see the spectrum and the main acquisition parameters, without starting any processing software. In the Icons view, Finder shows a miniature of the spectrum instead of a generic file icon.

## Features

- Preview of `.DTA` files: spectrum plot with the magnetic field axis and intensity axis.
- Preview of `.DSC` files: acquisition parameters (microwave frequency and power, modulation amplitude, number of scans, date, title, sample, comment) and the spectrum plot.
- Finder thumbnails for spectrum files.
- Clear error messages for damaged or unsupported files.
- Ukrainian user interface; light and dark appearance.

Supported data: one-dimensional, real-valued BES3T datasets with a linear field axis, as written by Bruker Xenon.

## Requirements

- macOS 14 Sonoma or later, Apple Silicon.
- Xcode 16 or later to build.

## Status

In development. Build and installation instructions will be added with the first release.

## License

[MIT](LICENSE) © 2026 Andrii Uriadov
