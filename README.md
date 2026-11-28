# VIctory — Linux Proton Patch

A Linux/Proton-adapted fork of [Belobug/VIctory-Belobug-AMD](https://github.com/Belobug/VIctory-Belobug-AMD) (originally based on [VIctory](https://github.com/Marvisak/VIctory)), a compatibility layer that runs an Xbox Series title from user-supplied files.

This repository focuses on **building and running the layer natively on Linux via Wine / `umu-run` + `GE-Proton`** with PowerShell (`pwsh`) launcher adaptation and MinGW cross-compilation from Linux.

**This repository contains no game files, code or assets.** You need your own copy of the game. It is not affiliated with or endorsed by the game's developer or publisher.

## Where it stands (2026-11-27)

### Linux / Proton Port Status (Fedora Linux)

Tested on **Fedora Linux** with an **Intel Core i5-10400F**, **16 GB RAM**, and an **AMD Radeon RX 580 2048SP (8 GB VRAM, Polaris)** using `umu-run` and `GE-Proton`:

| Stage | Status |
|---|---|
| Cross-compilation (`x86_64-pc-windows-gnu`) | Working (`cargo build --locked --target x86_64-pc-windows-gnu --profile diag -p victory --features diagnostics`) |
| Launcher (`scripts/play.ps1` via `pwsh` + `umu-run` / `GE-Proton`) | Working |
| Title boot, menus, and loading screens | Working |
| In-game simulation & audio loop | Working (in-game dialogue and audio play past loading) |
| Active world rendering on AMD RX 580 (Polaris) | **Blocked (black screen)** — Polaris lacks hardware Direct3D 12 Feature Level 12_2, mesh shaders, and Shader Model 6.6 required by active gameplay |

> **Hardware Note:** While the compatibility layer, Wine/Proton translation (`vkd3d-proton`), and game simulation boot and run past loading on Linux, GPUs with **Direct3D 12 Feature Level 12_2, Shader Model 6.6, and mesh shader support** (such as RDNA 2/3 or RTX 20/30/40+ cards) are still required to render the 3D world.

### Upstream Baseline Benchmarks (Windows 11, RX 7900 XTX)

From upstream `VIctory-Belobug-AMD` on a Windows 11 PC with an Intel i9-12900K, 64 GB RAM, and Radeon RX 7900 XTX (24 GB VRAM, ray tracing off):

| | |
|---|---|
| City street, Series S profile, renderer patches 1, 2, 5, 6 and 7 on | about 45 ms a frame (about 22 fps, 44.9 ms in run merge-5) |
| Same, patches 1, 2, 5 and 6 | 45.6 ms, p95 47 ms |
| Same, patches 1, 2 and 5 | 47.3 ms (about 21 fps), p95 49 ms |
| Series X profile, patches 1+2 | about 53 ms (about 19 fps) |
| Same scene before the patches | 57-75 ms (13-17 fps) |
| Shaders the title uses that translate | all of them (25,790 of 25,985; the rest are unused geometry shaders) |
| Memory | about 30 GB of private memory, 10.5 GB of VRAM: **64 GB of RAM recommended** for full Windows/12_2 runs |

## What is different in this fork

- **Linux-native launcher workflow (`scripts/play.ps1`):** Adapted to run under PowerShell Core (`pwsh`) on Linux, launching `victory.exe` and the target executable through `umu-run` and `GE-Proton` with an isolated Wine prefix (`~/.wine-victory`) instead of Windows-only process/path assumptions.
- **Linux cross-compilation support:** Configured to compile `victory.exe` directly on Linux targeting `x86_64-pc-windows-gnu` via `mingw-w64` without needing a Windows build machine.
- **Upstream renderer & runtime architecture:** Preserves the upstream `VIctory-Belobug-AMD` / `avatarmanz` renderer patches (`VICTORY_PORT_*`), async submission pipeline, copy-queue texture uploads, frame replay tools, and `VICTORY_KBM_GTA` input mapping.

## How to build and run on Linux

### Prerequisites

- **OS:** Linux x86_64 (tested on Fedora 44)
- **CPU:** x86_64 with AVX2
- **GPU:** Vulkan 1.3 capable GPU with D3D12 Feature Level 12_2, Shader Model 6.6, and mesh shader support via `vkd3d-proton` (RX 580 / Polaris will boot to audio/menus only)
- **Toolchain & Runtime:**
  - Rust toolchain (`rustup` with target `x86_64-pc-windows-gnu`)
  - MinGW-w64 cross-compiler (`mingw64-gcc` on Fedora)
  - PowerShell (`pwsh`)
  - `umu-launcher` (`umu-run`) and `GE-Proton`
- Your own dump of the title

### 1. Clone and configure

```bash
git clone [https://github.com/KernelKannibal/VIctory-Belobug-AMD-Linux-Proton-Patch.git](https://github.com/KernelKannibal/VIctory-Belobug-AMD-Linux-Proton-Patch.git)
cd VIctory-Belobug-AMD-Linux-Proton-Patch
cp victory.example.toml victory.toml   # set your paths outside this repository

### 2. Cross-compile victory.exe on Linux

```bash

rustup target add x86_64-pc-windows-gnu
cargo build --locked --target x86_64-pc-windows-gnu --profile diag -p victory --features diagnostics


### 3. Launch via pswsh + umu-run/GE-Proton

```bash
pwsh -NoProfile -Command "./scripts/play.ps1 -Exe '/path/to/game_scarlett_master.exe' -Safe -More @{VICTORY_OUTPUT='1920x1080'}"


## Extra launch arguements:

-Safe : Disables experimental fast paths; use it first when troubleshooting.


