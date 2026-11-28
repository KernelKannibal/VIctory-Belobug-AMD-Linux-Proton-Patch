# VIctory — Linux Proton Patch

A Linux/Proton-adapted fork of [Belobug/VIctory-Belobug-AMD](https://github.com/Belobug/VIctory-Belobug-AMD) (originally based on [VIctory](https://github.com/Marvisak/VIctory)), a compatibility layer that runs an Xbox Series title from user-supplied files.

This repository focuses on **building and running the layer natively on Linux via Wine / `umu-run` + `GE-Proton`** with PowerShell (`pwsh`) launcher adaptation and MinGW cross-compilation from Linux.

**This repository contains no game files, code or assets.** You need your own copy of the game. It is not affiliated with or endorsed by the game's developer or publisher.

## Where it stands (2026-11-27)

### Linux / Proton Port Status (Fedora Linux)

Tested on **Fedora Linux** with an **Intel Core i5-10400F**, **16 GB RAM**, and an **AMD Radeon RX 580 (8 GB VRAM, Polaris)** using `umu-run` and `GE-Proton`:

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

- **OS:** Linux x86_64 (tested on Fedora)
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
git clone https://github.com/KernelKannibal/VIctory-Belobug-AMD-Linux-Proton-Patch.git
cd VIctory-Belobug-AMD-Linux-Proton-Patch
cp victory.example.toml victory.toml   # set your paths outside this repository
```

### 2. Cross-compile `victory.exe` on Linux

```bash
rustup target add x86_64-pc-windows-gnu
cargo build --locked --target x86_64-pc-windows-gnu --profile diag -p victory --features diagnostics
```

### 3. Launch via `pwsh` + `umu-run` / `GE-Proton`

```bash
pwsh -NoProfile -Command "./scripts/play.ps1 -Exe '/path/to/game_scarlett_master.exe' -Safe -More @{VICTORY_OUTPUT='1920x1080'}"
```

- `-Safe` disables experimental fast paths; use it first when troubleshooting.
- `-RayTracing` enables the title's ray-traced indirect lighting.
- Set `PROTON_LOG=1` or `VKD3D_DEBUG=warn` in your environment to inspect `vkd3d-proton` and Wine logs under `~/steam-*.log`.

### Ahead-of-time shader & pipeline warm-up (optional)

Both commands can be run through `umu-run` before your first session:

```bash
umu-run target/x86_64-pc-windows-gnu/diag/victory.exe shaders <path-to-shader-archives>
umu-run target/x86_64-pc-windows-gnu/diag/victory.exe warm --used
```

## Switches & Configuration

### Renderer patches (off by default while tested)

| Switch | What it does |
|---|---|
| `VICTORY_PORT_CONSTANTS=1` | The title's 174 MB constants heap is read by the card where the title writes it: no uploads, no fills |
| `VICTORY_PORT_DESCRIPTORS=1` | The title's descriptor-table stores are patched (byte-checked) to report the slots they write, instead of a scan of ~600,000 slots a frame |
| `VICTORY_PORT_CBV=1` | Translated shaders read constant buffers in place as raw bytes (~22,000 fills a frame to none; -4.7 ms) |
| `VICTORY_PORT_GUARD=1` | The write guards' lock is shared by faults and refreshes, with a claim per 64 KiB block; the submission's planning runs beside it |
| `VICTORY_PORT_JOURNAL=1` | The heaps' records are asked for at the title's submit, and the journal's notes are split into 64 parts with locks of their own |

### Other switches

| Switch | What it does |
|---|---|
| `--console series-s` | The Series S profile: 1080p output, about 5 ms faster, a softer picture |
| `VICTORY_OUTPUT=1920x1080` | The title renders to that output size itself (Series X profile; about 16 ms less card time) |
| `VICTORY_FRAME_INTERVAL_MS=16.667` | Lets the title go above 30 fps (menus and videos reach 60; the game's clock stays right) |
| `VICTORY_AMBIENT_SETTLE` | How fast light settles after walking indoors (on by default, `250,3`; `0` turns it off) |
| `VICTORY_TEXTURE_STORE=1` | Converted textures kept between runs (about 8 ms a frame for now: off) |
| `VICTORY_KBM_GTA=1` | Optional GTA V PC-style keyboard and mouse mapping (`F2` or `` ` `` toggles mouse-look, LMB/RMB = RT/LT, `Shift` = A, `Space` = X, `R` = B, `F` = Y, `Tab` = LB, `Q` = RB, `Ctrl` = L3, `E` = D-pad Right, `V` = View). Tune with `VICTORY_MOUSE_SENS` and `VICTORY_MOUSE_INVERT_Y=1` |

Commands, debugging switches, and upstream documentation: [docs/README-fxceless.md](docs/README-fxceless.md).

## Credits

This is a tree of other people's work with Linux/Proton support added on top:

- **[KernelKannibal](https://github.com/KernelKannibal)**: Linux `umu-run` / `GE-Proton` integration, PowerShell Core (`pwsh`) launcher adaptation, and `x86_64-pc-windows-gnu` cross-compilation workflow.
- **[VIctory](https://github.com/Marvisak/VIctory)** by Marvisak and its contributors: the loader, the runtime services, the Direct3D 12 back end and the shader recompiler.
- **[fxceless/victory-fork](https://github.com/fxceless/victory-fork)**: the fork this lineage started from, and the people whose pull requests it carries.
- **[DexNom/VIctory](https://github.com/DexNom/VIctory)**: ray tracing fixes, cube gradients, sparse textures, and FidelityFX bridge.
- **[Belobug/VIctory-Belobug-AMD](https://github.com/Belobug/VIctory-Belobug-AMD)**: the upstream AMD fork, ambient light idea, pipeline workers, and work by romainhedouin.
- **[avatarmanz/VIctory-7900XTX](https://github.com/avatarmanz/VIctory-7900XTX)**: renderer porting patches (`VICTORY_PORT_*`), async submission pipeline, and frame replay tooling.
- **[FQY55kai/ZJOU-VICTORY](https://github.com/FQY55kai/ZJOU-VICTORY)**.
- **[myokex/victory-amd](https://github.com/myokex/victory-amd)**: the guard over every view of a page (with Spexivus, joroyt and tightfall), and Joshua Odom's reads into title memory.
- **Geckomacabre** and **cxy0072019-sketch**: the texture read-back.
- **[XCL](https://github.com/ivall/xcl)** (GPL-2.0-only) was read for how the same title behaves under another layer; no code of it is here.

## License

GPL-3.0-or-later, as VIctory. See [LICENSE](LICENSE); the one file that is not covered is named in [docs/asset-policy.md](docs/asset-policy.md).
