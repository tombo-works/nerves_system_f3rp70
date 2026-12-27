# Developer & Maintainer Guide (`nerves_system_f3rp70`)

English | [日本語](for-developers.ja.md)

This document is for developers customizing `nerves_system_f3rp70`, building the system artifact locally, or maintaining releases. For application usage, see [README.md](../README.md).

## Building Locally

System artifact builds (`mix nerves.artifact.build`) run inside Docker/Podman with `~/.nerves/dl` mounted at `/workspace/dl` (host builds/burning require `fwup >= 1.12.0`).

```sh
mix deps.get
mix nerves.artifact.build
mix nerves.artifact.checksum
```

> **Note (Pre-release Local BSP Cache):** Until the `f3rp70-linux-bsp` tag referenced by `HOST_F3RP70_BSP_VERSION` in `package/f3rp70-bsp/f3rp70-bsp.mk` is published on GitHub, pre-populate the Buildroot download cache from a local clone of `../f3rp70-linux-bsp` before running `mix nerves.artifact.build` (replace `<VERSION>` with `HOST_F3RP70_BSP_VERSION`, e.g. `0.1.0-rc.3`):
>
> ```sh
> mkdir -p ~/.nerves/dl/f3rp70-bsp
> git -C ../f3rp70-linux-bsp archive --format=tar.gz \
>   --prefix=f3rp70-bsp-<VERSION>/ \
>   -o ~/.nerves/dl/f3rp70-bsp/f3rp70-bsp-<VERSION>.tar.gz HEAD
> ```

### Toolchain & Buildroot Notes

- **External toolchain**: Uses `BR2_TOOLCHAIN_EXTERNAL_CUSTOM=y` with `nerves_toolchain_armv7_nerves_linux_gnueabihf v15.3.1` (`3EB2D2F`, GCC 15.3 / glibc 2.43 / Linux 6.0 headers). `BR2_TOOLCHAIN_EXTERNAL_FORTRAN=y` and `BR2_TOOLCHAIN_EXTERNAL_OPENMP=y` are required by Buildroot's external toolchain checks because the prebuilt Nerves toolchain includes Fortran and OpenMP.
- **FPU / NEON**: Both Buildroot (`BR2_ARM_ENABLE_NEON=y`, `BR2_ARM_FPU_NEON=y`) and `mix.exs` (`TARGET_GCC_FLAGS` `-mfpu=neon`) target Cortex-A9 VFPv3-D32 + NEON, and the kernel enables `CONFIG_KERNEL_MODE_NEON=y` with NEON crypto drivers (`CONFIG_CRYPTO_AES_ARM_BS`, `CONFIG_CRYPTO_CHACHA20_NEON`, `CONFIG_CRYPTO_POLY1305_ARM`).
- **Networking packages & Ethernet PHY patch**: `BR2_PACKAGE_NFTABLES=y` automatically selects `BR2_PACKAGE_LIBNFTNL` and `BR2_PACKAGE_LIBMNL` (also used by `vintage_net`), and the kernel enables `CONFIG_NF_LOG_SYSLOG=y` so `nft` `log` rules work out of the box. If you remove `BR2_PACKAGE_NFTABLES`, re-enable `BR2_PACKAGE_LIBMNL=y`. `BR2_PACKAGE_LIBNL=y` is also enabled so standard `mix nerves.new` projects using `nerves_pack` compile without removing `vintage_net_wifi`. For the KSZ9031 8 ms FLP timing patch rationale and link-partner troubleshooting, see [`f3rp70-linux-bsp` `docs/architecture.md`](https://github.com/tombo-works/f3rp70-linux-bsp/blob/main/docs/architecture.md).
- **Hostname / board ID**: `/etc/boardid.config` falls back to the lower 6 hex digits of `eth0`'s MAC address (`-b macaddr -n 6`) when no U-Boot serial number is provisioned, and `erlinit.config` assigns hostnames as `nerves-%-.6s`.

## Switching Between `PREEMPT_RT` ON and OFF

`PREEMPT_RT` is enabled by default on the [CIP Linux](https://www.cip-project.org/) 6.12 kernel via `patch-6.12.111-rt21.patch.xz` and `f3rp70-rt.fragment`. To build a non-RT kernel in a custom system, make two edits in `nerves_defconfig`:

1. Remove the `BR2_LINUX_KERNEL_PATCH=...` line.
2. Remove `${HOST_DIR}/share/f3rp70-bsp/configs/f3rp70-rt.fragment` from `BR2_LINUX_KERNEL_CONFIG_FRAGMENT_FILES`.

## Partition Layout

All partitions in `fwup/fwup_include/fwup-common.conf` are 1 MiB-aligned (512-byte sectors). Minimum SD card size is ~1.1 GiB (2 GiB+ recommended). Note that `fwup` uses 0-based MBR partition indices (`p0`/`p1`/`p2`), which correspond to Linux `/dev/rootdisk0p1`/`p2`/`p3` (`/dev/mmcblk0p*` on SD1 or `/dev/mmcblk1p*` on SD2).

| Region | Start Sector | Sector Count | Size | Notes |
| --- | ---: | ---: | --- | --- |
| MBR | `0` | `1` | 512 B | Swapped between `mbr-a` and `mbr-b` on OTA |
| `uboot-env` (Nerves KV) | `16` (`0x2000`) | `16` | 8 KiB | `/etc/fw_env.config` (not read by factory QSPI U-Boot) |
| `BOOT_A` (`p0*`, FAT32) | `2048` (1 MiB) | `65536` | 32 MiB | `uEnv.txt`, `zImage`, `zynq-f3rp70.dtb` |
| `BOOT_B` (`p0*`, FAT32) | `67584` (33 MiB) | `65536` | 32 MiB | Slot B boot files |
| `ROOTFS_A` (`p1*`) | `133120` (65 MiB) | `524288` | 256 MiB | SquashFS / EROFS / RO ext4 |
| `ROOTFS_B` (`p1*`) | `657408` (321 MiB) | `524288` | 256 MiB | Slot B rootfs |
| `APP` (`p2`, `f2fs`) | `1181696` (577 MiB) | `1048576` (`expand=true`) | 512 MiB+ | `/root`, auto-formatted on first boot |

## Watchdog Architecture

- **PS Watchdog (`cdns_wdt`, `/dev/watchdog0`)**: Built with `CONFIG_WATCHDOG_NOWAYOUT=y` and owned by `nerves_heart` (10 s WDT timeout, 5 s pet interval, 30 s VM heartbeat timeout). During debugging, pause resets with `:heart.set_cmd("snooze")`.
- **FA-M3 BIC Watchdog (`/dev/m3wdt`)**: Independent hardware watchdog provided by `f3rp70-m3wdt`; disabled by default on driver probe.

## Maintainer Release Checklist

1. Publish the `f3rp70-linux-bsp` release tag (e.g. `v0.1.0`) under `https://github.com/tombo-works/f3rp70-linux-bsp`.
2. Add `package/f3rp70-bsp/f3rp70-bsp.hash` with the SHA-256 of the released tarball and license files.
3. Update `VERSION` (e.g. `0.5.0`) and `CHANGELOG.md`, verify `MIX_ENV=docs mix docs --warnings-as-errors` and `mix hex.build --unpack`.
4. Merge to `main`, push the `v0.5.0` tag, and verify GitHub Actions builds and attaches `nerves_system_f3rp70-portable-0.5.0-<FINGERPRINT>.tar.gz` to the GitHub Release.
5. Remove any stale local `~/.nerves/dl/nerves_system_f3rp70-portable-0.5.0-*.tar.gz` cache, run `mix nerves.artifact.checksum` to hash the published GitHub Release tarball, commit `checksum.exs`, and run `mix hex.publish`.
