# Yokogawa F3RP70 (Y2038 Ready)

[![Hex version](https://img.shields.io/hexpm/v/nerves_system_f3rp70.svg "Hex version")](https://hex.pm/packages/nerves_system_f3rp70)
[![HexDocs](https://img.shields.io/badge/hex-docs-lightgreen.svg)](https://hexdocs.pm/nerves_system_f3rp70/)
[![License](https://img.shields.io/hexpm/l/nerves_system_f3rp70.svg)](LICENSE)
[![CI](https://github.com/tombo-works/nerves_system_f3rp70/actions/workflows/ci.yaml/badge.svg)](https://github.com/tombo-works/nerves_system_f3rp70/actions/workflows/ci.yaml)

English | [日本語](README.ja.md)

Base **Nerves 2** system for the **Yokogawa e-RT3 F3RP70-2L** general-purpose OS-compatible CPU module
([Yokogawa e-RT3 CPU module page](https://www.yokogawa.com/solutions/products-and-services/control/control-devices/real-time-os-based-machine-controllers/ert3-products/ert3-products-cpu/)).

![F3RP70 image](assets/images/F3RP70.png)
<br><sup>[Image is provided by Yokogawa Electric Corporation](https://www.yokogawa.com/)</sup>

Key highlights:

- **CIP Linux 6.12 LTS (`PREEMPT_RT`)**: Built on the [Civil Infrastructure Platform (CIP)](https://www.cip-project.org/) long-term support Linux 6.12 kernel with real-time preemption enabled by default.
- **Linux 4.14–equivalent Yokogawa FA-M3 support**: All 12 open-source F3RP70 board and FA-M3 bus drivers from [`f3rp70-linux-bsp`](https://github.com/tombo-works/f3rp70-linux-bsp) are built into the kernel (`/dev/m3*`), providing FA-M3 backplane kernel feature parity with Yokogawa's official Linux 4.14 distribution (all 8 `/dev/m3*` devices / 127 `libm3.so` C APIs, digital/analog I/O, high-speed DMA/DPRAM, multi-CPU M-commands, FL-net, expansion subunits, RAS/WDT, and SRAM/RTC) with verified compatibility for user-supplied `libm3.so`.
- **Year 2038 (Y2038) ready**: Full 64-bit `time_t` (`BR2_TIME_BITS_64=y`) across the core 32-bit ARM userspace, Erlang/OTP 29 runtime, C NIFs, and battery-backed RTC (1970–2069 UTC). See [docs/y2038.md](docs/y2038.md).
- **Non-destructive SD boot & A/B OTA**: Leaves the factory QSPI U-Boot untouched. Insert the SD card to run Nerves 2 with A/B OTA upgrades; remove it to return to the factory prompt.
- **Industrial networking built in**: Dual 1 Gbps Ethernet plus `nftables` (`nft`, firewall / NAT / port forwarding / `log`), `WireGuard`, `TUN`, 802.1Q VLAN, L2 Bridge, and NEON kernel crypto acceleration (AES, ChaCha20, Poly1305).

> **Note (`v0.5.0` Breaking Change):** This release targets **Nerves 2 only** and replaces the legacy 4.14 kernel with a monolithic CIP Linux 6.12 kernel (`f3rp70-linux-bsp`). The partition layout is 1 MiB-aligned and uses `f2fs` for `/root`; re-flashing the SD card (`mix burn` / `complete`) is required when upgrading from `v0.4.x`.

## Hardware & Feature Summary

| Feature | Description |
| --- | --- |
| CPU | Dual 32-bit ARM Cortex-A9 MPCore @ 866 MHz (VFPv3-D32 / NEON) |
| Memory | 1 GiB DDR3 SDRAM |
| Storage (SD) | Two SD slots: front SD1 (`/dev/mmcblk0`, priority) and internal SD2 (`/dev/mmcblk1`); boots automatically from either slot |
| Storage (Onboard) | QSPI NOR (`/dev/mtd2` trailing 64 KiB RO), 256 MiB parallel NOR (`/dev/mtd0`), battery-backed SRAM (`/dev/mtd1`) |
| Linux kernel | [CIP Linux](https://www.cip-project.org/) `6.12.111-cip32` + `rt21` (`PREEMPT_RT`, monolithic) |
| Rootfs | SquashFS, EROFS, or read-only ext4 |
| Application data | `f2fs` on `/root` (`/dev/rootdisk0p3`, auto-formatted on first boot) |
| UART / IEx terminal | `ttyPS0` (115200 8N1, console only) |
| Ethernet | Dual 1 Gbps (`eth0`, `eth1`) |
| Networking | `nftables` (`nft`, incl. `log`), `WireGuard`, `TUN`, 802.1Q VLAN, L2 Bridge |
| FA-M3 / PLC bus | 12 built-in drivers (`/dev/m3*`, Linux 4.14 FA-M3 backplane feature parity) via `f3rp70-linux-bsp` |
| GPIO | Internal only (`gpiochip0`, no external pins; use `/dev/m3io` for I/O) |
| I2C | Internal only (`/dev/i2c-0`, `/dev/i2c-1`, no external pins) |
| SPI | Internal only (`spi1.0`, unbound by default, no external pins) |
| Watchdog | Cadence PS WDT (`nerves_heart`, `NOWAYOUT`) and separate FA-M3 BIC WDT (`/dev/m3wdt`) |
| RTC | Battery-backed RTC (`/dev/rtc0`, 1970–2069 UTC) |

## Using

Add `:f3rp70` to `@all_targets` (for projects generated with `mix nerves.new`) and add `:nerves_system_f3rp70` to `deps/0` in your Nerves 2 project's `mix.exs`:

```elixir
@all_targets [:rpi, :rpi0, :rpi2, :rpi3, :rpi3a, :rpi4, :rpi5, :bbb, :osd32mp1, :x86_64, :grisp2, :mangopi_mq_pro, :f3rp70]

defp deps do
  [
    {:nerves, "~> 2.0 or ~> 2.0.0-dev", runtime: false},
    {:nerves_system_f3rp70, "~> 0.5.0", runtime: false, targets: :f3rp70}
  ]
end
```

Standard `mix nerves.new` projects using `nerves_pack` compile out of the box (`BR2_PACKAGE_LIBNL=y` is enabled in this system, so you do not need to remove `vintage_net_wifi`). Use the published Hex package rather than a direct Git tag reference (`github: ..., tag: ...`), because `checksum.exs` is recorded after the CI release artifact is uploaded.

Build and burn to a full-size SD card (2 GiB or larger recommended; requires `fwup >= 1.12.0` on the host):

```sh
export MIX_TARGET=f3rp70
mix deps.get
mix firmware
mix burn
```

Insert the SD card into either the **front SD1 slot** (priority if both slots contain a bootable SD) or the **internal SD2 slot** and connect a serial console (`115200 8N1`) to access IEx on `ttyPS0`. When no U-Boot serial number is provisioned, the board falls back to the lower 6 hex digits of `eth0`'s MAC address (`nerves-<6-hex>.local`).

If you want to customize this Nerves system, switch `PREEMPT_RT` ON/OFF, or build the system artifact locally, see [docs/for-developers.md](docs/for-developers.md).

## Networking

The board has two 1 Gbps Ethernet interfaces (`eth0` and `eth1`). Here is an example `:vintage_net` configuration enabling one static and one DHCP interface:

```elixir
config :vintage_net,
  config: [
    {"eth0",
     %{
       type: VintageNetEthernet,
       ipv4: %{
         method: :static,
         address: "192.168.3.72",
         prefix_length: 24,
         gateway: "192.168.3.1",
         name_servers: ["192.168.3.1"]
       }
     }},
    {"eth1",
     %{
       type: VintageNetEthernet,
       ipv4: %{method: :dhcp}
     }}
  ]
```

The monolithic kernel also includes built-in support for `nftables` (with the `nft` CLI for firewall rules, NAT, and port forwarding), `WireGuard`, `/dev/net/tun` (for Tailscale/OpenVPN), 802.1Q VLANs, and L2 bridging (`ip link add ... type bridge` / `brctl`).

## FA-M3 Modules & `libm3.so`

All 12 resident drivers from [`f3rp70-linux-bsp`](https://github.com/tombo-works/f3rp70-linux-bsp) (`f3rp70-{syshw,sram,rtc,bus,m3sysctl,m3io,m3cpu,m3ras,m3dev,m3wdt,m3mcom,m3flnet}`) are built into the kernel and initialize automatically in 3-tier dependency order before the Erlang VM starts—implementing FA-M3 backplane kernel functionality equivalent to Yokogawa's official Linux 4.14 distribution and exposing `/dev/m3sysctl`, `/dev/m3io`, `/dev/m3cpu`, `/dev/m3ras`, `/dev/m3dev`, `/dev/m3wdt`, `/dev/m3mcom`, and `/dev/m3flnet`.

### Quick Setup for User-Supplied `libm3.so`

Because Yokogawa's proprietary userspace libraries are not redistributed with this system, place `libm3.so.1.0.2` (and its relative symlink `libm3.so.1`) from your own licensed F3RP70 installation into your application's `rootfs_overlay/usr/lib/`:

```text
rootfs_overlay/
└── usr/
    └── lib/
        ├── libm3.so.1.0.2
        └── libm3.so.1 -> libm3.so.1.0.2
```

No `LD_LIBRARY_PATH` is required. For the full `/dev/m3*` device table, ABI contract, and Elixir C NIF / Port cross-linking examples, see [docs/libm3-compatibility.md](docs/libm3-compatibility.md).

## Year 2038 (Y2038) Support

Although the Zynq-7000 Cortex-A9 is a 32-bit ARM CPU, this system enables **64-bit `time_t` (`BR2_TIME_BITS_64=y`)** across the core OS, Erlang/OTP 29 runtime (all 33 OTP ELFs audited with zero 32-bit `time_t` symbols, verified at year 2040 on hardware), and `TARGET_GCC_FLAGS` (`-D_FILE_OFFSET_BITS=64 -D_TIME_BITS=64`), paired with the battery-backed RTC driver supporting **1970–2069**.

> **Warning (C++ & Rustler NIFs):** The Erlang/OTP 29 runtime, core OS, and C NIFs are fully 64-bit `time_t`. However, `libstdc++.so.6` from the official Nerves ARM32 toolchain is built with 32-bit `time_t`: **do NOT use `std::chrono::system_clock` or `std::filesystem` timestamp APIs in C++ NIFs** (use POSIX `<time.h>` or Erlang time APIs instead). In **Rustler** NIFs, **do NOT use the `libc` crate** for time, `stat`, or OS-struct FFI (use Rust `std` or Erlang APIs instead). See **[docs/y2038.md — NIF Guidelines](docs/y2038.md#nif-guidelines)** before writing native code.

- For full details—including **[C/C++ & Rustler NIF guidelines](docs/y2038.md#nif-guidelines)**, `libm3.so` ABI compatibility, and post-2038 boot-time RTC sync—see [docs/y2038.md](docs/y2038.md).

## Root Filesystem Formats

Nerves 2 supports selecting the root filesystem format in your application's `config/config.exs`:

- `:squashfs` (default) — requires `sqfstar` (`squashfs-tools` 4.5+) on the build host.
- `:erofs` — requires `mkfs.erofs` (`erofs-utils` 1.8+ recommended) on the build host.
- `:ext4` (read-only) — requires `mkfs.ext4` (`e2fsprogs` 1.47.1+ built with `libarchive`) on the build host.

> **Note (Ubuntu 24.04 Host Tool Versions):** Ubuntu 24.04 ships `erofs-utils 1.7.1`, which has an upstream `--tar=f` corruption bug when `-Efragments,ztailpacking` is passed. If you use `:erofs` on Ubuntu 24.04, omit those flags in `config/config.exs`:
>
> ```elixir
> config :nerves, :firmware,
>   rootfs_type:
>     {:erofs,
>      [
>        "-b", "4096",
>        "-C", "16384",
>        "-zlz4hc,level=12",
>        "-T", "0",
>        "-U", "00000000-0000-0000-0000-000000000000"
>      ]}
> ```
>
> Ubuntu 24.04 also ships `e2fsprogs 1.47.0` (without `-d <tarball>` support); upgrade `e2fsprogs` to `1.47.1+` if you need `:ext4` rootfs images.

## Boot Configuration & OTA

### Boot Slot & Overriding `uEnv.txt`

The same firmware image boots automatically from **either front SD1 (`/dev/mmcblk0`) or internal SD2 (`/dev/mmcblk1`) with zero configuration changes**: factory QSPI U-Boot sets `${bootenv_drv}` (`0` for SD1, `1` for SD2; SD1 takes priority if both slots hold a bootable SD), and `erlinit` maps `/dev/rootdisk0` / `/dev/rootdisk0p3` to the active boot disk automatically. `bootdelay=0` is set by default.

To customize `uEnv.txt` (such as setting `bootdelay=2` or custom kernel arguments) without copying `fwup.conf`, override the `F3RP70_UENV_TXT` variable that `fwup` reads from the environment:

- **Per-command (CLI):**
  ```sh
  F3RP70_UENV_TXT=config/uEnv.txt mix firmware
  ```
- **Persistent in your project (`config/config.exs`):**
  ```elixir
  # Uses config/uEnv.txt
  System.put_env("F3RP70_UENV_TXT", Path.expand("uEnv.txt", __DIR__))
  ```

To pause at the factory U-Boot prompt during development or recovery, either remove the boot SD card or set `bootdelay=2` in `uEnv.txt`.

### A/B OTA Upgrades, Firmware Validation, and Watchdog

This system uses an **MBR-swap A/B layout** so the factory QSPI U-Boot is never modified:

- Initial provisioning (`complete`) marks the firmware validated (`nerves_fw_validated="1"`).
- OTA upgrades (`upgrade.a` / `upgrade.b`) require the currently running slot to be validated and write the new slot as **unvalidated (`nerves_fw_validated="0"`)**.
- After booting the new slot, your application (or `nerves_hub_link`) must call `Nerves.Runtime.validate_firmware/0` once self-checks pass, or `Nerves.Runtime.revert/0` to switch back to the previous slot.
- **Power-loss / boot-failure recovery**: Because OTA updates `uboot-env` and then rewrites the SD MBR (and factory QSPI U-Boot has no automatic rollback), a power loss during that brief window or a broken kernel requires removing the SD card and re-burning it on a host PC (`mix burn`) or swapping in a known-good SD card. Factory QSPI U-Boot remains untouched.
- **Hardware watchdog (`CONFIG_WATCHDOG_NOWAYOUT=y`)**: Once `nerves_heart` opens `/dev/watchdog0` (`cdns_wdt`), it cannot be stopped and hard-resets the module within 10 s if not petted. During interactive debugging, pause resets with `:heart.set_cmd("snooze")` (see [docs/for-developers.md](docs/for-developers.md#watchdog-architecture)).

## Limitations

- **Supported hardware**: Verified on **F3RP70-2L** (`zynq-f3rp70.dtb`). Other F3RP70 variants (such as `F3RP70-1R`) are not yet verified.
- **Factory QSPI NOR protection & MTD map**: **Never erase or write to the factory QSPI NOR flash**—it holds the non-redistributable factory `BOOT.BIN` (FSBL, FPGA bitstream, and U-Boot) and board MAC/model data, and corrupting it can brick the module. Only the trailing 64 KiB is exposed read-only as `/dev/mtd2` (`reserved`, with `CONFIG_MTD_SPI_NOR_SWP_KEEP=y` and `CONFIG_MTD_PARTITIONED_MASTER=n` keeping the `BOOT.BIN` region unexposed); `/dev/mtd0` is the 256 MiB parallel NOR (`user`), and `/dev/mtd1` is the 7.5 MiB battery-backed user SRAM (`user sram`).
- **No automatic bootloader rollback**: Because the factory QSPI U-Boot is fixed and A/B switching rewrites the SD MBR, kernel boot failures do not automatically fall back to the previous slot (recover by re-burning or swapping the SD card).
- **SD card recommendation**: Use full-size SD cards (without microSD adapters) for reliable long-term operation. Both front SD1 (`/dev/mmcblk0`, priority) and internal SD2 (`/dev/mmcblk1`) boot automatically with no configuration changes.
- **Non-RT verification scope**: Non-RT builds are supported via 2-line configuration change (see [docs/for-developers.md](docs/for-developers.md)), while hardware verification has been performed with `PREEMPT_RT` enabled.
- **Side PCI connector (PCI host for `F3UM13-2N` 8-port RS-232C utility module)**: Not yet supported. We intend to support it, but do not currently have access to a physical `F3UM13-2N` module for hardware verification; hardware loans or testing collaboration via [GitHub Issues](https://github.com/tombo-works/f3rp70-linux-bsp/issues) are warmly welcome.
- **Internal GPIO / I2C / SPI only**: F3RP70-2L has no external user GPIO/I2C/SPI pin header (use FA-M3 I/O modules via `/dev/m3io` for external I/O). `/dev/i2c-1` is shared with the onboard front-panel LED/COM/MODE controller—avoid unintended writes. `SPI0` (`spi1.0`, `ykgw,f3rp70-spi-port`) has `spidev` built in but is unbound by default per upstream Linux DT rules (bind via `driver_override` only if needed).

## Proprietary Binaries

This system does **not** include or redistribute any proprietary Yokogawa userspace libraries, daemons, or utilities (such as `libm3.so`, `libert3dgc.so`, or `ert3dgsd`). If your application requires `libm3.so`, supply it from your own licensed F3RP70 installation via `rootfs_overlay/usr/lib/`.

## License

Except for the product image noted below, all code, configuration, and documentation in this repository are licensed under Apache-2.0, GPL-2.0-only, or CC0-1.0 (see [LICENSE](LICENSE), `REUSE.toml`, and `LICENSES/`). The F3RP70 product image in `assets/images/F3RP70.png` is provided by Yokogawa Electric Corporation (`LicenseRef-Yokogawa-Product-Image`) with all rights reserved by Yokogawa Electric Corporation and may not be reused outside this project without permission.

## Disclaimer & Trademarks

- This is an independent, unofficial open-source project maintained by Tombo Works and is **not** affiliated with, endorsed by, sponsored by, or supported by Yokogawa Electric Corporation. Please do not contact Yokogawa Electric Corporation for support regarding this project.
- This software and documentation are provided "AS IS", without warranty of any kind, express or implied. Users are solely responsible for validating suitability and safety before deploying on physical equipment.
- "Yokogawa", "FA-M3", and "e-RT3" are trademarks or registered trademarks of Yokogawa Electric Corporation. "Linux" is the registered trademark of Linus Torvalds. "Debian" is the registered trademark of Software in the Public Interest, Inc. Other company and product names mentioned are trademarks or registered trademarks of their respective owners.
