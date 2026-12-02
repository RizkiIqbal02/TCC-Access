# TCC • Access

A small native macOS app that lists your installed apps and lets you **Allow / Deny / Reset**
their privacy permissions (TCC) with a click.

Made for Hackintosh setups (e.g. AMD) where AMFI has to stay disabled. On those systems macOS
silently denies permission prompts for third-party apps, so Microphone, Camera, Screen Recording
and friends can never be granted from System Settings. TCC • Access grants them directly.

## Features

- Lists apps from `/Applications`, `~/Applications` and (optionally) system apps
- Search by app name or bundle ID
- Per app, one card per permission with a **Not set / Allow / Deny** switch
- Filter to only apps that already have a permission set
- Reset all permissions of an app, reveal it in Finder
- Supported permissions: Microphone, Camera, Screen Recording, Accessibility, Input Monitoring,
  Full Disk Access, Photos, Contacts, Calendars, Documents, Downloads, Desktop
- Does not need Full Disk Access itself

## Requirements

- macOS 14 or newer (developed and tested on macOS 26 Tahoe, x86_64 Hackintosh)
- Xcode or the Command Line Tools (`xcode-select --install`) to build
- **AMFI disabled** (e.g. `amfi_get_out_of_my_way=0x1` boot-arg). The app relies on the private
  entitlement `com.apple.private.tcc.manager`, which macOS only honors for ad-hoc signed apps
  when AMFI is off. On a normal Mac with AMFI on, the app will open but changes will not apply.

## Install

```sh
git clone https://github.com/RizkiIqbal02/TCC-Access.git
cd TCC-Access
./build.sh install     # builds and copies to /Applications
```

Or just build without installing:

```sh
./build.sh             # -> build/TCC • Access.app
open "build/TCC • Access.app"
```

## Usage

1. Open **TCC • Access**.
2. Pick an app in the left list (use the search box if needed).
3. For each permission choose:
   - **Allow**: grant the permission
   - **Deny**: explicitly deny it
   - **Not set**: remove the entry, so the app asks again next time
4. **Restart the target app**. Apps that are already running do not pick up the change.

Toolbar buttons:

| Button | What it does |
| --- | --- |
| Shield with check | Show only apps that already have at least one permission set |
| Apple logo | Also show Apple system apps (hidden by default) |
| Circular arrow | Reload the app list and permissions |

The dot on each card shows the state: green = allowed, red = denied, gray = not set.

## How it works

The app loads the private `TCC.framework` at runtime and calls:

- `TCCAccessCopyInformation` to read current permissions
- `TCCAccessSetForBundle(service, bundle, allow)` to allow or deny
- `TCCAccessResetForBundle` to reset

This replaces the old command-line approach. Upstream `tccplus` writes *Denied* on macOS 26
because the private API gained an `allow` argument; this app passes it correctly.

## Troubleshooting

- **Nothing changes after clicking Allow:** AMFI is probably enabled, or the target app was not
  restarted. Check with `nvram boot-args`.
- **App missing from the list:** it is outside the scanned folders. Apps that already have a TCC
  entry are always listed, wherever they live.
- **Build error about `swiftc`:** run `xcode-select --install`.
- **Gatekeeper warning when opening a copied build:** the app is ad-hoc signed. Right-click, Open,
  or run `xattr -dr com.apple.quarantine "/Applications/TCC • Access.app"`.

## Project layout

```
Sources/            SwiftUI app (UI, store, private TCC bridge)
Resources/          Info.plist and the tcc.manager entitlement
tools/make_icon.swift   generates the app icon at build time
build.sh            builds, signs (ad-hoc + entitlement) and optionally installs
```

## Disclaimer

Uses private Apple APIs and bypasses the normal consent flow. Intended for your own machine.
Use at your own risk; it may break with future macOS updates.

---

## Ringkasan (Bahasa Indonesia)

TCC • Access adalah aplikasi untuk mengatur izin privasi (Mic, Kamera, Screen Recording, dll.)
per aplikasi dengan GUI. Cocok untuk Hackintosh yang AMFI-nya harus mati, sehingga prompt izin
app pihak ketiga selalu ditolak.

1. Pastikan AMFI dimatikan (`amfi_get_out_of_my_way=0x1`) dan Command Line Tools terpasang.
2. `git clone` repo ini, lalu jalankan `./build.sh install`.
3. Buka **TCC • Access**, pilih app, atur **Allow / Deny / Not set** per izin.
4. **Restart app tujuan** supaya perubahan berlaku.
