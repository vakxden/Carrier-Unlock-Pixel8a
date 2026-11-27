# Carrier-Unlock-Pixel8a

Shell-based toolkit for Google Pixel 8a (`akita`) organized to support multiple Android build IDs.

## Supported Builds

| Build ID | Device | Profile | Documentation |
| --- | --- | --- | --- |
| `CP2A.260805.005` | Pixel 8a (`akita`) | `builds/CP2A.260805.005/` | [docs/CP2A.260805.005.md](docs/CP2A.260805.005.md) |
| `CP3A.261005.005` | Pixel 8a (`akita`) | `builds/CP3A.261005.005/` | [docs/CP3A.261005.005.md](docs/CP3A.261005.005.md) |

## Repository Structure

```text
Carrier-Unlock-Pixel8a/
├── README.md
├── .gitignore
├── scripts/
│   ├── get_root.sh                 # Entry point: detects build (or --build <ID>) and runs builds/<ID>/root.sh
│   ├── unlock_sim.sh               # Shared carrier unlock script
│   └── lib/
│       └── common.sh               # Shared shell helpers (adb, logging, reboot, KSU check)
├── builds/                         # Self-contained per-build profiles
│   ├── CP2A.260805.005/
│   │   ├── root.sh
│   │   ├── akita-CP2A.260805.005.ksym.tsv
│   │   └── exploit/
│   └── CP3A.261005.005/
│       ├── root.sh
│       ├── akita-CP3A.261005.005.ksym.tsv
│       └── exploit/
├── tools/                          # Shared utilities
│   ├── patcher.sh
│   ├── parse_carrier_lock.sh
│   └── rollback.sh
├── third_party/                    # Shared third-party components
│   └── kernelsu-next/
│       ├── bin/ksud-pixel
│       └── modules/android14-6.1_kernelsu_v3.3.0.ko
└── docs/                           # Per-build notes and logs
    ├── CP2A.260805.005.md
    └── CP3A.261005.005.md
```

## Usage

1. List available build profiles:
   ```bash
   ./scripts/get_root.sh --list
   ```
2. Run build-specific Stage 1 + Stage 2 (auto-detects `ro.build.display.id`, or override with `--build`):
   ```bash
   ./scripts/get_root.sh
   # or
   ./scripts/get_root.sh --build CP3A.261005.005
   ```
3. Run the shared unlock script:
   ```bash
   ./scripts/unlock_sim.sh
   ```

## Adding a New Build

1. Create `builds/<BUILD_ID>/` with:
   - `root.sh` (executable)
   - `akita-<BUILD_ID>.ksym.tsv`
   - `exploit/` (build-specific binaries/helpers)
2. Add notes/logs in `docs/<BUILD_ID>.md` and list the build in the table above.

## Test Environment

- OS: Debian GNU/Linux 12 (bookworm)
- Dependencies: `adb`, `xmlstarlet`, `readelf`, `gawk`, `xxd`, `dd`

## Credits

- Root-My-Pixel: https://github.com/alex193a/Root-My-Pixel
- Root-My-Pixel-Pixel6a: https://github.com/DurkaEbanaya/Root-My-Pixel-Pixel6a
- Pixel-Timer: https://github.com/Sirpixelalittle/Pixel-Timer/tree/main
