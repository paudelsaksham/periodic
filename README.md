# Periodic Table

A quiet, keyboard-friendly periodic table of the elements for Omarchy. Browse elements, explore details, search, and practice with study mode.

## Build

```sh
./bin/build
./bin/test
```

Run `build/periodic` directly, or install it as an Omarchy package:

```sh
./bin/install
```

The app follows the active Omarchy theme. It opens with **Super + P** when that shortcut is bound.

## Shortcuts

- Arrow keys: move through the table
- `Ctrl+F` or `/`: search
- `R`: choose a random element
- `E` or `?`: shortcuts
- `Q`: quit

Other in-app shortcuts are listed with `E` or `?`.

## Package

`pkgbuild/PKGBUILD`, `pkgbuild/periodic.desktop`, and `pkgbuild/periodic.svg` package the app for Arch Linux. The launcher name and window app id are `periodic`.
