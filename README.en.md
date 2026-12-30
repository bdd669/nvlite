# NVLITE

A batch script that unpacks an NVIDIA driver package and keeps only the driver.

Drag an official driver `.exe` onto it. You get a folder about 700 MB smaller than a full
extract, containing the driver, the installer, and nothing else.

[中文说明](README.md)

> **Current version: v1.0** (clean rewrite from the original script; v4.x is no longer maintained; v1.0 has not been tested on real hardware yet).
>
> **This code was written by AI.** What has been tested, what hasn't, and what can go wrong
> is all in [DISCLAIMER.md](DISCLAIMER.md). Worth a look before you run it.

---

## Why

NVIDIA driver packages ship with an App, telemetry, an auto-updater, and a screenshot tool
most people never open. If you just want the driver, there is no official way to get only that.
NVLITE is a small script that pulls out the parts needed to install and drops the rest.

It does not modify the driver itself. Every file that ends up in the output folder is an
unaltered, signed binary from NVIDIA's own package.

## Usage

1. Drag the official NVIDIA driver `.exe` onto `NVLITE.bat`
2. Wait a minute or two
3. Open the folder it created (`621.40-Desktop-Win11`)
4. Run `Setup.exe` inside it

You need one of these installed, because the driver package is a 7-Zip self-extractor:

- **NanaZip** — `NanaZipC.exe` (tested)
- **7-Zip** — `7z.exe`, `7za.exe`, `7zz.exe`, `7zr.exe`
- **Bandizip** — `bz.exe`
- **WinRAR** — `WinRAR.exe`

Only the command-line versions work. Windows' built-in "Extract All" cannot read this format.
The script searches common install locations first, then the script's own folder, then `PATH`
(install directories first, to avoid running a same-named file from Downloads).
If it still can't find one, you can set `ZMANUAL` at the top of the script to a full path.

## What gets kept

```
Display.Driver      the driver itself, plus the service the Control Panel needs
NVI2                installer engine — Setup.exe won't start without it
setup.exe           installation entry point
setup.cfg           installer config
ListDevices.txt     device list
EULA.txt            license text
PhysX               physics engine        (optional, see config)
HDAudio             HDMI/DP audio          (optional, see config)
```

## What gets dropped

The whole extraction is limited to the list above, so these are never decompressed at all:

- NVIDIA App / GeForce Experience
- the background container services NVIDIA App runs on
- telemetry
- the auto-updater
- Ansel

PPC (USB Type-C driver) is not kept; older cards with a USB-C / VirtualLink port that need it should use the full official package.

There is also a post-extraction filter that removes consent-page declarations from
`setup.cfg`. Those declarations point at HTML files inside NVIDIA App's folder, which we
don't extract, and leaving them in makes the installer fail looking for missing files.

## Config

Two variables near the top:

```bat
set "REQ=Display.Driver NVI2 setup.exe setup.cfg ListDevices.txt"
set "EXTRA=PhysX HDAudio EULA.txt"
```

`EXTRA` is where you trim further. Drop `PhysX` to save about 50 MB (only a handful of older
games use GPU physics). Drop `HDAudio` to save about 20 MB (only matters if you play sound
through monitor or TV speakers — headphones and desktop speakers don't use it).

**Do not delete files inside `Display.Driver`.** Removing `NvCamera` previously made the
installer abort with "required files are missing" during its System check. Details in
[docs/technical-notes-zh.md](docs/technical-notes-zh.md).

## The Control Panel situation

Since driver `32.0.16.1060` (roughly the 610 series), NVIDIA stopped bundling the classic
Control Panel with the driver. It now lives inside NVIDIA App as a sub-component.

So on a current driver, this script produces an installation without a Control Panel. You
have two options:

1. Install **NVIDIA Control Panel** from the Microsoft Store afterwards (it's a standalone
   app, does not require NVIDIA App)
2. Use the official full package if you need the App

I have not tested option 1 myself. The container service it depends on (`Display.NvContainer`)
is inside `Display.Driver` and does get extracted, so it should work, but I can't promise it.

On drivers before 610, the Control Panel is still in the package and this whole section
doesn't apply.

## Laptops

Don't use this on a laptop. `NVPCF` isn't extracted, which means Dynamic Boost may stop
working and games can run slower when plugged in. Use the official package instead.

## Other things worth knowing

- **Frame drops or instability?** The driver files are untouched NVIDIA binaries. Check the
  signature yourself:
  ```powershell
  (Get-AuthenticodeSignature C:\Windows\System32\drivers\nvlddmkm.sys).Status
  ```
  `Valid` means it's the genuine signed file.

- **Anti-cheat?** It checks driver signatures and running services. The signature is intact,
  and this removes a service rather than adding one.

- **Will it delete my files?** The output folder name is deterministic, and the script only
  deletes a folder it created itself — it looks for `nvlite_log.txt` inside. If a folder with
  that name exists without the marker, it stops and asks you to rename or remove it.

- **Updating drivers?** Download the new package and drag it on again. There's no auto-updater,
  which is the point.

- **Only `.exe` packages.** Not `.zip`.

- **Path limitation.** This script has no `DROP` directory walk. Paths with spaces,
  parentheses, Chinese characters, `&` and `!` are quoted with delayed expansion disabled,
  but v1.0 has not been tested on real hardware yet.

## Tested

Existing records from [DISCLAIMER.md](DISCLAIMER.md) (the v1.0 rewrite itself has not been tested on real hardware yet):

| Driver | Package | Result |
|---|---|---|
| 621.24 | desktop, 991 MiB | generated, installed, driver active |
| 621.40 | desktop, 988 MiB | generated, installed, driver active |

Windows 11 x64, NanaZip (Microsoft Store version) as the extractor.

**Nothing other than NanaZip has been run on real hardware.** The 7-Zip, Bandizip and WinRAR
branches have their argument syntax researched and the code written, but none of them was
exercised against an actual NVIDIA package. If one fails, use NanaZip.

## Optional: GPU global profile tuning (untested)

`gpu-tune/` provides standalone, opt-in global driver profile scripts (targeted at **RTX 2060**). They require [NVIDIA Profile Inspector](https://github.com/Orbmu2k/nvidiaProfileInspector/releases) (the scripts never download anything automatically).

- **How to run**: Place `nvidiaProfileInspector.exe` from the official Releases page into `gpu-tune/`, then right-click `gpu-tune\Optimize_GPU.bat` and run as administrator. It exports a backup (`backup_before_opt.nip`) via `-exportCustomized` first and refuses to modify anything if no new backup file is created, then imports `NVLITE_Global_Perf.nip`.
- **How to undo**: Right-click `gpu-tune\Restore_GPU.bat` and run as administrator to re-import `backup_before_opt.nip`. If those 5 settings were pure driver defaults before running (absent from the backup), open NPI, select `Base Profile`, and click `Restore defaults` to clear them completely.
- **Changed settings (`Base Profile` global only, no per-game profiles)**:

| Setting | SettingID | Value | Rationale & tradeoff |
|---|---|---|---|
| Preferred refresh rate | `6600001` (`0x0064B541`) | `1` (Highest available) | Avoids fullscreen games opening below monitor max refresh rate |
| Maximum pre-rendered frames | `8102046` (`0x007BA09E`) | `1` | Equivalent to Low Latency Mode: On (caps DX9/11 frame queue to 1; avoids legacy `0x0005F543` rejected by some newer drivers) |
| Shader disk cache maximum size | `11306135` (`0x00AC8497`) | `10240` (10 GB) | Reduces cache eviction stutter while keeping a bounded cap |
| Texture filtering - Quality | `13510289` (`0x00CE2691`) | `20` (High performance) | Relaxes filtering quality slightly for lower filtering cost |
| Power management mode | `274197361` (`0x1057EB71`) | `1` (Prefer maximum performance) | Reduces downclocking between scenes; **increases idle power draw** |

- **Status**: The scripts and `.nip` file have **not been tested on real hardware yet**; no FPS gain is claimed.

## License

MIT. See [LICENSE](LICENSE).

Not affiliated with NVIDIA. NVIDIA, GeForce and related marks are trademarks of
NVIDIA Corporation.

## For whoever maintains this next

Project conventions, current state, open items and past decisions live in
[`AGENTS.md`](AGENTS.md) and [`HANDOFF.md`](HANDOFF.md).
