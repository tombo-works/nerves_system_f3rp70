# 開発者・メンテナガイド（`nerves_system_f3rp70`）

[English](for-developers.md) | 日本語

本書は、`nerves_system_f3rp70` のカスタマイズ、システム artifact のローカルビルド、およびリリース保守を行う開発者向けのガイドです。アプリケーション利用手順は [README.ja.md](../README.ja.md) を参照してください。

## ローカルビルド手順

システム artifact のビルド（`mix nerves.artifact.build`）は Docker / Podman コンテナ内で実行され、`~/.nerves/dl` が `/workspace/dl` へマウントされます（ホストでのビルド・書込みには `fwup >= 1.12.0` が必要です）。

```sh
mix deps.get
mix nerves.artifact.build
mix nerves.artifact.checksum
```

> **注記（リリース前のローカル BSP キャッシュ）:** `package/f3rp70-bsp/f3rp70-bsp.mk` の `HOST_F3RP70_BSP_VERSION` に対応する `f3rp70-linux-bsp` タグが GitHub 上で公開される前にローカルビルドする場合は、`mix nerves.artifact.build` 実行前に `../f3rp70-linux-bsp` から Buildroot ダウンロードキャッシュを事前作成してください（`<VERSION>` は `HOST_F3RP70_BSP_VERSION` の値、例 `0.1.0-rc.3` へ置換）：
>
> ```sh
> mkdir -p ~/.nerves/dl/f3rp70-bsp
> git -C ../f3rp70-linux-bsp archive --format=tar.gz \
>   --prefix=f3rp70-bsp-<VERSION>/ \
>   -o ~/.nerves/dl/f3rp70-bsp/f3rp70-bsp-<VERSION>.tar.gz HEAD
> ```

### ツールチェーン・Buildroot の注意点

- **外部ツールチェーン**: `BR2_TOOLCHAIN_EXTERNAL_CUSTOM=y` と `nerves_toolchain_armv7_nerves_linux_gnueabihf v15.3.1`（`3EB2D2F`, GCC 15.3 / glibc 2.43 / Linux 6.0 headers）を使用します。Nerves 公式ツールチェーンに Fortran / OpenMP が含まれるため、Buildroot 外部ツールチェーン検査仕様上 `BR2_TOOLCHAIN_EXTERNAL_FORTRAN=y` および `BR2_TOOLCHAIN_EXTERNAL_OPENMP=y` が必須です。
- **FPU / NEON**: Buildroot（`BR2_ARM_ENABLE_NEON=y`, `BR2_ARM_FPU_NEON=y`）と `mix.exs`（`TARGET_GCC_FLAGS` `-mfpu=neon`）の双方を Cortex-A9 VFPv3-D32 + NEON で統一しており、カーネル側でも `CONFIG_KERNEL_MODE_NEON=y` および NEON 暗号ドライバ（`CONFIG_CRYPTO_AES_ARM_BS`・`CONFIG_CRYPTO_CHACHA20_NEON`・`CONFIG_CRYPTO_POLY1305_ARM`）を有効化しています。
- **ネットワークパッケージ ＆ Ethernet PHY パッチ**: `BR2_PACKAGE_NFTABLES=y` が `BR2_PACKAGE_LIBNFTNL` と `BR2_PACKAGE_LIBMNL`（`vintage_net` も使用）を自動選択し、カーネル側では `CONFIG_NF_LOG_SYSLOG=y` を有効化して `nft` の `log` ルールに対応しています。`BR2_PACKAGE_NFTABLES` を外す場合は `BR2_PACKAGE_LIBMNL=y` を明示有効化してください。また `BR2_PACKAGE_LIBNL=y` を有効化しているため、`nerves_pack` を含む標準の `mix nerves.new` プロジェクトを `vintage_net_wifi` の除外なしでビルドできます。なお KSZ9031 の 8 ms FLP パッチ適用理由と特定スイッチとの相性切り分け指針は [`f3rp70-linux-bsp` `docs/architecture.ja.md`](https://github.com/tombo-works/f3rp70-linux-bsp/blob/main/docs/architecture.ja.md) を参照してください。
- **ホスト名・ボード ID**: `/etc/boardid.config` は U-Boot シリアル番号未設定時に `eth0` の MAC アドレス下位 6 桁へフォールバック（`-b macaddr -n 6`）し、`erlinit.config` が `nerves-%-.6s` としてホスト名を付与します。

## `PREEMPT_RT` の ON / OFF 切替

既定では [CIP Linux](https://www.cip-project.org/) 6.12 カーネルへ `patch-6.12.111-rt21.patch.xz` と `f3rp70-rt.fragment` を適用して `PREEMPT_RT` を有効化しています。カスタムシステムで非 RT カーネルをビルドするには、`nerves_defconfig` の次の 2 箇所を編集します：

1. `BR2_LINUX_KERNEL_PATCH=...` 行を削除する。
2. `BR2_LINUX_KERNEL_CONFIG_FRAGMENT_FILES` から `${HOST_DIR}/share/f3rp70-bsp/configs/f3rp70-rt.fragment` を削除する。

## パーティションレイアウト

`fwup/fwup_include/fwup-common.conf` の全パーティションは 1 MiB 境界（512 バイトセクタ）へ整列しています。最小 SD 容量は約 1.1 GiB（2 GiB 以上推奨）です。なお `fwup` の MBR インデックスは 0 始まり（`p0`/`p1`/`p2`）であり、Linux の `/dev/rootdisk0p1`/`p2`/`p3`（SD1 時は `/dev/mmcblk0p*`、SD2 時は `/dev/mmcblk1p*`）に対応します。

| 領域 | 開始セクタ | セクタ数 | サイズ | 備考 |
| --- | ---: | ---: | --- | --- |
| MBR | `0` | `1` | 512 B | OTA 時に `mbr-a` / `mbr-b` をスワップ |
| `uboot-env`（Nerves KV） | `16` (`0x2000`) | `16` | 8 KiB | `/etc/fw_env.config`（工場 QSPI U-Boot 非関与） |
| `BOOT_A`（`p0*`, FAT32） | `2048` (1 MiB) | `65536` | 32 MiB | `uEnv.txt`, `zImage`, `zynq-f3rp70.dtb` |
| `BOOT_B`（`p0*`, FAT32） | `67584` (33 MiB) | `65536` | 32 MiB | Slot B ブートファイル |
| `ROOTFS_A`（`p1*`） | `133120` (65 MiB) | `524288` | 256 MiB | SquashFS / EROFS / RO ext4 |
| `ROOTFS_B`（`p1*`） | `657408` (321 MiB) | `524288` | 256 MiB | Slot B Rootfs |
| `APP`（`p2`, `f2fs`） | `1181696` (577 MiB) | `1048576` (`expand=true`) | 512 MiB+ | `/root`、初回起動時に自動フォーマット |

## Watchdog アーキテクチャ

- **PS Watchdog（`cdns_wdt`, `/dev/watchdog0`）**: `CONFIG_WATCHDOG_NOWAYOUT=y` で組み込み、`nerves_heart` が管理します（WDT タイムアウト 10 秒、pet 間隔 5 秒、VM ハートビート 30 秒）。デバッグ時は `:heart.set_cmd("snooze")` で一時猶予できます。
- **FA-M3 BIC Watchdog（`/dev/m3wdt`）**: `f3rp70-m3wdt` が提供する独立ハードウェア WDT です（probe 時既定無効）。

## メンテナ向けリリースチェックリスト

1. `https://github.com/tombo-works/f3rp70-linux-bsp` で `f3rp70-linux-bsp` のリリースタグ（例: `v0.1.0`）を公開する。
2. 公開 tarball とライセンス 4 ファイルの SHA-256 を `package/f3rp70-bsp/f3rp70-bsp.hash` へ記載する。
3. `VERSION`（例: `0.5.0`）と `CHANGELOG.md` を更新し、`MIX_ENV=docs mix docs --warnings-as-errors` と `mix hex.build --unpack` を確認する。
4. `main` へ統合して `v0.5.0` タグを push し、GitHub Actions が `nerves_system_f3rp70-portable-0.5.0-<FINGERPRINT>.tar.gz` をビルド・GitHub Release へ自動添付したことを確認する。
5. ローカルに残っている `~/.nerves/dl/nerves_system_f3rp70-portable-0.5.0-*.tar.gz` キャッシュを退避/削除したうえで `mix nerves.artifact.checksum` を実行し、公開 Release 実ファイルから `checksum.exs` を確定・コミットして `mix hex.publish` を実行する。
