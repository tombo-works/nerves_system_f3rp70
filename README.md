# F3RP70 Support (`nerves_system_f3rp70`)

Base **Nerves 2** system for the **Yokogawa e-RT3 F3RP70-2L** industrial PLC CPU module, powered by **CIP Linux 6.12** (`PREEMPT_RT` enabled by default) and the open-source [`f3rp70-linux-bsp`](https://github.com/pojiro/f3rp70-linux-bsp).

![F3RP70 image](assets/images/F3RP70.png)
<br><sup>[Image is provided by Yokogawa Electric Corporation](https://www.yokogawa.com/)</sup>

> **Breaking Change (`v0.5.0`):** This release targets **Nerves 2 only** and replaces the legacy Yokogawa 4.14 kernel with a custom monolithic CIP Linux 6.12 kernel (`f3rp70-linux-bsp`). The partition layout is 1 MiB-aligned and uses `f2fs` for `/root`; re-flashing the SD card (`complete`) is required when upgrading from `v0.4.x`.

## Hardware & Feature Summary

| Feature | Description |
| --- | --- |
| Target board | Yokogawa F3RP70-2L (`zynq-f3rp70.dtb`, Xilinx Zynq-7000 XC7Z020) |
| CPU | Dual ARM Cortex-A9 MPCore @ 866 MHz (VFPv3 / NEON) |
| Memory | 1 GiB DDR3 SDRAM |
| Storage | Two SD slots (front SD1 = `/dev/mmcblk0` default boot, internal SD2 = `/dev/mmcblk1` data), QSPI NOR, 256 MiB parallel NOR, battery-backed SRAM |
| Linux kernel | CIP Linux `6.12.111-cip32` + `rt21` (`PREEMPT_RT`, monolithic `# CONFIG_MODULES is not set`, 12 F3RP70 drivers built-in `=y`) |
| Rootfs formats | SquashFS (default, per-CPU parallel decompression), EROFS, read-only ext4 (selectable in the application's Nerves 2 config) |
| Application data (`/root`) | `f2fs` on `/dev/mmcblk0p3` (auto-formatted on first boot, expands to remaining SD space) |
| IEx console | Zynq PS UART0 (`ttyPS0`, 115200 8N1) |
| Ethernet & Networking | Dual 1 Gbps (`eth0`, `eth1`), `TUN`, `WireGuard`, 802.1Q VLAN, L2 Bridge, `nftables` (`nft`, filter / NAT / port forwarding) |
| FA-M3 / Board drivers | Built-in `f3rp70-{syshw,sram,rtc,bus,m3sysctl,m3io,m3cpu,m3ras,m3dev,m3wdt,m3mcom,m3flnet}` (`/dev/m3*`, `/dev/rtc0`) |
| Watchdog | Cadence PS WDT (`CONFIG_WATCHDOG_NOWAYOUT=y`) managed by `nerves_heart`; FA-M3 BIC WDT (`/dev/m3wdt`) is separate and disabled by default on probe |
| GPIO | `gpiochip0` (Linux GPIO cdev) |
| I2C | `/dev/i2c-0`, `/dev/i2c-1` (`/dev/i2c-1` is shared with the onboard LED/COM/MODE controller) |
| SPI | SPI0 (`spi1.0`, `spidev` built-in, unbound by default; bind via `driver_override` if needed) |
| RTC | Battery-backed RTC (`/dev/rtc0`, 1970–2069, `f3rp70_rtc.allow_set_time=1`) |
| Wi-Fi / Bluetooth / USB / Display | No |

## Using with Nerves 2

Add `:nerves_system_f3rp70` to your Nerves 2 project dependencies and build with `MIX_TARGET=f3rp70`.

### Boot Slot, `uEnv.txt` Override, and Boot Delay

By default, this system boots from the **front SD1 slot (`/dev/mmcblk0`)**, leaving the internal SD2 slot (`/dev/mmcblk1`) free for data storage, and sets `bootdelay=0` for fast, unattended boots on the factory QSPI U-Boot.

To customize `uEnv.txt` (e.g., setting `bootdelay=2` or custom `bootargs`) without copying `fwup.conf`, override `F3RP70_UENV_TXT` when building firmware (or provide a custom `fwup_conf` in your Nerves config):

```sh
F3RP70_UENV_TXT=config/uEnv.txt mix firmware
```

To pause at the U-Boot prompt during development or recovery, either remove the front SD card (falls back to the QSPI prompt) or set `bootdelay=2` in `uEnv.txt` on the boot FAT32 partition.

If you want to reverse the slots and boot from **internal SD2 (`/dev/mmcblk1`)** while using SD1 for data, override all four target-device references in your application:

1. `uEnv.txt` via `F3RP70_UENV_TXT` (or `fwup_conf`): change `boot_mmc=0` to `boot_mmc=1`.
2. `fwup` variables: set `NERVES_FW_DEVPATH=/dev/mmcblk1` and `NERVES_FW_APPLICATION_PART0_DEVPATH=/dev/mmcblk1p3`.
3. `rootfs_overlay/etc/erlinit.config`: mount `/dev/mmcblk1p3` on `/root`.
4. `rootfs_overlay/etc/fw_env.config`: point to `/dev/mmcblk1`.

### OTA Upgrades & Firmware Validation

This system uses an **MBR-swap A/B layout** so the factory QSPI U-Boot is never modified:

- Initial provisioning (`complete`) marks the firmware validated (`nerves_fw_validated="1"`).
- OTA upgrades (`upgrade.a` / `upgrade.b`) require the currently running slot to be validated and write the new slot as **unvalidated (`nerves_fw_validated="0"`)**.
- Your application (or `nerves_hub_link`) is responsible for calling `Nerves.Runtime.validate_firmware/0` after self-checks pass, or `Nerves.Runtime.revert/0` to switch back to the previous slot.
- **Limitation:** Because the factory QSPI U-Boot is fixed and A/B switching is done by rewriting the SD MBR, **automatic bootloader rollback on kernel boot failure is not supported**.

### Switching Between `PREEMPT_RT` ON and OFF

`PREEMPT_RT` is enabled by default. To build a non-RT kernel in a custom system, remove the `BR2_LINUX_KERNEL_PATCH` line and drop `f3rp70-rt.fragment` from `BR2_LINUX_KERNEL_CONFIG_FRAGMENT_FILES` in `nerves_defconfig`.

## Networking

Both 1 Gbps Ethernet ports (`eth0` and `eth1`) work with `:vintage_net_ethernet`:

```elixir
config :vintage_net,
  config: [
    {"eth0", %{type: VintageNetEthernet, ipv4: %{method: :dhcp}}},
    {"eth1", %{type: VintageNetEthernet, ipv4: %{method: :dhcp}}}
  ]
```

## Building Locally

Container builds (`mix nerves.artifact.build`) run inside Docker/Podman with `~/.nerves/dl` mounted at `/workspace/dl`. Before `f3rp70-linux-bsp` `v0.1.0` is published on GitHub, pre-populate the Buildroot download cache from a local clone of `../f3rp70-linux-bsp`:

```sh
mkdir -p ~/.nerves/dl/f3rp70-bsp
git -C ../f3rp70-linux-bsp archive --format=tar.gz \
  --prefix=f3rp70-bsp-0.1.0/ \
  -o ~/.nerves/dl/f3rp70-bsp/f3rp70-bsp-0.1.0.tar.gz HEAD

mix deps.get
mix nerves.artifact.build
mix nerves.artifact.checksum
```

### Host Tool Requirements for Application Firmware (`mix firmware`)

- `:squashfs` (default): `sqfstar` (`squashfs-tools` 4.5+)
- `:erofs`: `mkfs.erofs` (`erofs-utils` 1.8+ recommended; on Ubuntu 24.04 with `erofs-utils` 1.7.1, omit `-Efragments,ztailpacking` via `rootfs_type: {:erofs, ["-b", "4096", "-C", "16384", "-zlz4hc,level=12", "-T", "0", "-U", "00000000-0000-0000-0000-000000000000"]}` to avoid an upstream `--tar=f` corruption bug)
- `:ext4`: `mkfs.ext4` (`e2fsprogs` 1.47.1+ built with `libarchive` for `-d <tarball>` support)

## Limitations

- **Supported hardware**: Verified on **F3RP70-2L** (`zynq-f3rp70.dtb`). Other F3RP70 variants (such as F3RP70-1R) are not yet verified.
- **Default boot slot**: Configured for front SD1 (`/dev/mmcblk0`) boot by default; internal SD2 (`/dev/mmcblk1`) is intended for data unless explicitly overridden as described above.
- **No automatic bootloader rollback**: Because the factory QSPI U-Boot is fixed and A/B switching rewrites the SD MBR, kernel boot failures do not automatically fall back to the previous slot.
- **SPI0 / I2C1 notes**: `SPI0` (`spi1.0`, `ykgw,f3rp70-spi-port`) has `spidev` built in, but per upstream Linux DT rules it is not auto-bound to `/dev/spidev1.0` at boot (bind explicitly via `driver_override` if needed; external SPI0/I2C0 transfers are unverified). `/dev/i2c-1` is shared with the onboard LED/COM/MODE controller—avoid unintended writes.

## Release Notes

- **Maintainer release checklist**:
  1. Publish the `f3rp70-linux-bsp` release tag (e.g. `v0.1.0`) on GitHub and add `package/f3rp70-bsp/f3rp70-bsp.hash`.
  2. Update `VERSION` and `CHANGELOG.md`, run `mix nerves.artifact.build`, upload the artifact tarball to GitHub Releases, run `mix nerves.artifact.checksum`, and publish to Hex.
  3. After `f3rp70-linux-bsp` is published, expand `.github/workflows/ci.yaml` to add full artifact build and release-upload automation.

## Licensing & Proprietary Binaries

This system contains only open-source components (Apache-2.0 / GPL-2.0-only / GPL-2.0-or-later / CC0-1.0) and does **not** redistribute any proprietary Yokogawa userspace libraries or tools (such as `libm3.so`).
