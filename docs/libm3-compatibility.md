# `libm3` Compatibility & FA-M3 Usage Guide (`nerves_system_f3rp70`)

English | [日本語](libm3-compatibility.ja.md)

`nerves_system_f3rp70` builds all 12 resident drivers from [`f3rp70-linux-bsp`](https://github.com/tombo-works/f3rp70-linux-bsp) directly into the monolithic CIP Linux 6.12 kernel (`=y`). They initialize automatically in 3-tier dependency order before `erlinit` launches the Erlang VM, providing kernel-level FA-M3 backplane feature parity with Yokogawa's official Linux 4.14 distribution (all 8 `/dev/m3*` devices and all 127 public `libm3.so.1` C APIs; side PCI host for `F3UM` utility modules is not yet supported due to lack of verification hardware).

> **Note:** Proprietary Yokogawa userspace libraries, headers, and daemons (such as `libm3.so.1.0.2`, `libert3dgc.so`, or `ert3dgsd`) are **not** included in this system. Supply them from your own licensed F3RP70 environment via `rootfs_overlay`.

## Device Nodes Exposed at Boot

| Device Node | Driver (`=y`) | Primary Function |
| --- | --- | --- |
| `/dev/m3sysctl` | `f3rp70-m3sysctl` | Front LEDs, rotary/mode switches, battery/SD status, SRAM log (`/proc/m3log`) |
| `/dev/m3io` | `f3rp70-m3io` | FA-M3 I/O module read/write, interrupts, registers, burst DMA, SRAM store/restore |
| `/dev/m3cpu` | `f3rp70-m3cpu` | CPU configuration, inter-CPU signals, shared communication area, M-command client |
| `/dev/m3dev` | `f3rp70-m3dev` | Internal RAM/SRAM devices, shared/common devices, link devices (`L`/`W`) |
| `/dev/m3ras` | `f3rp70-m3ras` | Power-fail / battery-low / overheat events, LR/CPU checks, hard reset, FAIL contact |
| `/dev/m3wdt` | `f3rp70-m3wdt` | FA-M3 BIC watchdog (`RESET` / `HALT` / `SIG`, `CLOSESTOP`; disabled on probe) |
| `/dev/m3mcom` | `f3rp70-m3mcom` | Inter-CPU M-command receiver server (`/proc/m3mcom`) |
| `/dev/m3flnet` | `f3rp70-m3flnet` | FL-net (`F3LX02-2N`) cyclic refresh and message communication (`/proc/m3flnet`) |

Because Nerves mounts `devtmpfs` automatically and runs BEAM as `root` under `erlinit`, all `/dev/m3*` nodes are immediately accessible from Elixir NIFs and Ports.

## Deploying `libm3.so` via `rootfs_overlay`

Place your licensed `libm3.so.1.0.2` and its `SONAME` relative symlink inside your application's `rootfs_overlay/usr/lib/`:

```text
rootfs_overlay/
└── usr/
    └── lib/
        ├── libm3.so.1.0.2
        └── libm3.so.1 -> libm3.so.1.0.2
```

- **Enable `rootfs_overlay` in `config/config.exs`**: Ensure `config :nerves, :firmware, rootfs_overlay: "rootfs_overlay"` is configured.
- **No `LD_LIBRARY_PATH` required**: glibc's dynamic linker searches `/lib` and `/usr/lib` by default, so both C Ports and Elixir NIFs linked against `libm3.so.1` resolve it automatically without `RPATH` or `LD_LIBRARY_PATH`.
- **Keep the `libm3.so.1` symlink**: Nerves does not run `ldconfig` at boot. Keep `libm3.so.1 -> libm3.so.1.0.2` (relative symlink) in `rootfs_overlay/usr/lib/`.

## Cross-Linking Elixir C NIFs and Ports

When building a C NIF or Port (for example with `elixir_make`) that links against `libm3.so`, point the linker at your application's `rootfs_overlay/usr/lib` and your private headers directory while preserving `TARGET_GCC_FLAGS` (which enables NEON and 64-bit `time_t`):

```makefile
M3_INCLUDE_DIR ?= $(CURDIR)/c_src/yokogawa_include
M3_LIB_DIR     ?= $(NERVES_APP)/rootfs_overlay/usr/lib

CFLAGS  += -I$(M3_INCLUDE_DIR)
LDFLAGS += -L$(M3_LIB_DIR) -l:libm3.so.1
```

Because `libm3.so.1` opens `/dev/m3*` (except `/dev/m3wdt`) inside its shared-library constructor when loaded, monolithic `=y` initialization guarantees all 12 drivers are already ready by the time `:erlang.load_nif/2` runs.

## ABI & Y2038 Compatibility Notes

- **ARM32 little-endian ABI & custom errno**: All `/dev/m3*` ioctl layouts, SysV IPC interrupt notifications (`CONFIG_SYSVIPC=y`, `f3rp70_do_msgsnd()`), 8 MiB SRAM partitioning, and subsystem-specific negative errno codes (157–460 range) are preserved.
- **Optical expansion subunit (`F3LR01-0N`)**: Supports both boot-time automatic detection and runtime hot-add / power-cycle re-initialization for expansion subunits connected via `F3LR01-0N`.
- **Y2038 compatibility**: Static ABI audit and hardware verification confirmed that `libm3.so.1.0.2` imports zero `time_t` / `stat` symbols and runs unmodified from 64-bit `time_t` Elixir NIFs and C binaries past 2038. See [docs/y2038.md](y2038.md#proprietary-yokogawa-libraries) and [docs/y2038.md — NIF Guidelines](y2038.md#nif-guidelines).
