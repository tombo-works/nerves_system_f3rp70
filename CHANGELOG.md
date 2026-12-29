# Changelog

This project does NOT follow semantic versioning. The version increases as
follows:

1. Major version updates are breaking updates to the build infrastructure.
   These should be very rare.
2. Minor version updates are made for every major Buildroot release. This
   may also include Erlang/OTP and Linux kernel updates. These are made four
   times a year shortly after the Buildroot releases.
3. Patch version updates are made for Buildroot minor releases, Erlang/OTP
   releases, and Linux kernel updates. They're also made to fix bugs and add
   features to the build infrastructure.

## v0.5.1

* Changes
  * Update `host-f3rp70-bsp` to `f3rp70-linux-bsp v0.1.1`:
    * `f3rp70-rtc`: use an independent per-transfer 100 ms poll budget (`readl_poll_timeout`) to prevent false sticky faults under `PREEMPT_RT` preemption.
    * `f3rp70-sram`: delegate `user sram` (`mtd1`, 7.5 MiB) partition registration to standard kernel `ofpart` (`CONFIG_MTD_OF_PARTS=y`, fail-closed if partitions are absent) and write SRAM log ring payloads before advancing the cursor for power-loss safety.
    * `f3rp70-m3io` / `f3rp70-m3sysctl` / `f3rp70-m3wdt` / `f3rp70-m3mcom` / `f3rp70-m3flnet` / `f3rp70-m3ras` / `f3rp70-m3cpu` / `f3rp70-m3dev` / `f3rp70-bus`: normalize invalid I/O IRQ parameters (`-260`), track watchdog countdown via `ktime_get_raw()`, wake M-command/FL-net threads immediately on period shortening (`period_gen`), harden `m3sysctl` removal ordering, and streamline internal driver abstractions while preserving full 4.14 `libm3` ABI compatibility.

## v0.5.0

* Breaking Changes
  * Target **Nerves 2 only** (`BR2_PACKAGE_NERVES2_CONFIG=y`, `nerves_system_br 1.36.1`, Buildroot `2026.11`, Erlang/OTP `29.2`, `nerves_toolchain_armv7_nerves_linux_gnueabihf ~> 15.3.0`).
  * Replace legacy Yokogawa 4.14 kernel with monolithic CIP Linux `6.12.111-cip32` + `rt21` (`PREEMPT_RT`, `# CONFIG_MODULES is not set`, `CONFIG_LOCALVERSION=""`) via `f3rp70-linux-bsp v0.1.0` (`host-f3rp70-bsp`), including all 12 resident F3RP70 / FA-M3 drivers and optical expansion subunit (`F3LR01-0N`) support (boot-time scan, runtime hot-add, and power-cycle re-initialization).
  * Adopt 1 MiB-aligned A/B partition layout (`BOOT` 32 MiB, `ROOTFS` 256 MiB, `APP` `f2fs` on `/dev/rootdisk0p3`) with zero-config auto-boot from either front SD1 or internal SD2 (`${bootenv_drv}` in `boot/uEnv.txt` and `/dev/rootdisk0` / `/dev/rootdisk0p3` in `erlinit.config`, `fw_env.config`, and `fwup-common.conf`).
  * Support SquashFS, EROFS, and read-only ext4 root filesystems.
  * Replace `fwup-revert.conf` with `fwup/fwup-ops.conf` (`ops.fw` + `revert.fw` symlink) adopting modern slot-checked `validate.a` / `validate.b` / `validate.fail` tasks, and leave OTA `validate` to the user application (`nerves_fw_validated="0"` after upgrade).
  * Set `bootdelay=0` by default in `uEnv.txt` (user-adjustable) and enable `CONFIG_WATCHDOG_NOWAYOUT=y` for `nerves_heart`.
  * Enable 64-bit `time_t` (`BR2_TIME_BITS_64=y` + `-D_FILE_OFFSET_BITS=64 -D_TIME_BITS=64` in `TARGET_GCC_FLAGS`) and unify Cortex-A9 VFPv3-D32 / NEON (`BR2_ARM_FPU_NEON=y` + `-mfpu=neon`).
* Changes
  * Enable SquashFS per-CPU decompression, NEON kernel crypto acceleration (`CONFIG_KERNEL_MODE_NEON`, `AES_ARM_BS`, `CHACHA20_NEON`, `POLY1305_ARM`), `TUN`, `WireGuard`, 802.1Q VLAN, L2 Bridge, and `nftables` (`nft` + filter / NAT / port forwarding + `CONFIG_NF_LOG_SYSLOG=y`) in the monolithic kernel.
  * Support `F3RP70_UENV_TXT` override in `fwup/fwup.conf` and A/B-aware `provision.{a,b}` / `upgrade.unexpected.{a,b}` tasks.
  * Fall back to the lower 6 hex digits of `eth0`'s MAC address (`-b macaddr -n 6`) in `/etc/boardid.config` when no U-Boot serial number is provisioned, and assign hostnames with the last 6 characters (`nerves-%-.6s`).
  * Enable `BR2_PACKAGE_LIBNL=y` so standard `mix nerves.new` projects using `nerves_pack` compile without removing `vintage_net_wifi`.
  * Reorganize repository layout (`boot/`, `fwup/`, `scripts/`, `docs/`), unify under `github.com/tombo-works`, replace `.tool-versions` with `mise.toml`, add bilingual English/Japanese documentation (HexDocs 3-group sidebar), REUSE 3.3 metadata, pinned `f3rp70-bsp.hash`, and GitHub Actions CI with automated full artifact build and `v*` tag Release upload.

## v0.4.0

* Changes
  * update: [nerves_system_br](https://github.com/nerves-project/nerves_system_br) version from 1.17.3 to 1.20.3
    * Buildroot 2022.05
    * Erlang/OTP 25.0.2
  * update: [nerves](https://github.com/nerves-project/nerves) version from 1.7.11 to 1.8.0

## v0.3.2

This release updates Erlang/OTP from 24.1.2 to 24.1.4.

* Updated dependencies
  * [nerves_system_br v1.17.3](https://github.com/nerves-project/nerves_system_br/releases/tag/v1.17.3)
  * [Erlang/OTP 24.1.4](https://erlang.org/download/OTP-24.1.4.README).

## v0.3.1

This release fixes [a bug](https://github.com/tombo-works/nerves_system_f3rp70/issues/4) in v0.3.0 that blocked the Erlang VM starting.

## v0.3.0

This release updates to Buildroot 2021.08.1 and OTP 24.1.2.

* Updated dependencies
  * [Buildroot 2021.08.1](http://lists.busybox.net/pipermail/buildroot/2021-October/625642.html)
  * [nerves_system_br v1.17.2](https://github.com/nerves-project/nerves_system_br/releases/tag/v1.17.2)
  * [Erlang/OTP 24.1.2](https://erlang.org/download/OTP-24.1.2.README)

## v0.2.0

This release updates to Buildroot 2021.05 and OTP 24.0.3.

* Updated dependencies
  * [Buildroot 2021.05](http://lists.busybox.net/pipermail/buildroot/2021-June/311946.html)
  * [nerves_system_br v1.16.1](https://github.com/nerves-project/nerves_system_br/releases/tag/v1.16.1)
  * [Erlang/OTP 24.0.3](https://erlang.org/download/OTP-24.0.3.README)

## v0.1.0

* First bootable system
