# Yokogawa F3RP70 (Y2038 対応)

[![Hex version](https://img.shields.io/hexpm/v/nerves_system_f3rp70.svg "Hex version")](https://hex.pm/packages/nerves_system_f3rp70)
[![HexDocs](https://img.shields.io/badge/hex-docs-lightgreen.svg)](https://hexdocs.pm/nerves_system_f3rp70/)
[![License](https://img.shields.io/hexpm/l/nerves_system_f3rp70.svg)](LICENSE)
[![CI](https://github.com/tombo-works/nerves_system_f3rp70/actions/workflows/ci.yaml/badge.svg)](https://github.com/tombo-works/nerves_system_f3rp70/actions/workflows/ci.yaml)

[English](README.md) | 日本語

横河電機 **e-RT3 F3RP70-2L** 汎用OS対応CPUモジュール向けの **Nerves 2** ベースシステムです
（[横河電機 汎用OS対応CPUモジュール製品ページ](https://www.yokogawa.co.jp/solutions/products-and-services/control/control-devices/real-time-os-controller/rtos-cpu/rtos-osfree-cpu/)）。

![F3RP70 image](assets/images/F3RP70.png)
<br><sup>[Image is provided by Yokogawa Electric Corporation](https://www.yokogawa.co.jp/)</sup>

主な特長:

- **CIP Linux 6.12 LTS（`PREEMPT_RT`）**: [Civil Infrastructure Platform (CIP)](https://www.cip-project.org/) の長期サポート Linux 6.12 カーネルをベースとし、既定で `PREEMPT_RT` を有効化しています。
- **横河 Linux 4.14 相当の FA-M3 モジュール対応**: [`f3rp70-linux-bsp`](https://github.com/tombo-works/f3rp70-linux-bsp) のオープンソース F3RP70 基板・FA-M3 バスドライバ全 12 本をカーネル組込（`=y`）で収録しており、横河公式 Linux 4.14 の FA-M3 バックプレーン向けカーネル機能と同等水準（全 8 `/dev/m3*` デバイス・`libm3.so` 全 127 C API・デジタル/アナログ I/O・高速 DMA/DPRAM・マルチ CPU 連携・M コマンド・FL-net・増設ユニット・RAS/WDT・SRAM/RTC 等）を提供します。ユーザー配置の `libm3.so` との互換動作を実機確認済みです。
- **2038 年問題（Y2038）対応**: 32-bit ARM ユーザー空間・Erlang/OTP 29 ランタイム・C NIF・バッテリバックアップ RTC（1970〜2069 年 UTC）にわたり 64-bit `time_t`（`BR2_TIME_BITS_64=y`）を有効化しています。詳細は [docs/y2038.ja.md](docs/y2038.ja.md) を参照してください。
- **非破壊 SD 起動 ＆ A/B OTA**: 工場出荷 QSPI U-Boot を一切改変しません。SD カードを挿せば A/B OTA 対応の Nerves 2 が起動し、抜けば工場出荷プロンプトへ戻ります。
- **産業ネットワーク機能を標準装備**: Dual 1 Gbps Ethernet に加え、`nftables`（`nft` によるファイアウォール / NAT / ポートフォワーディング / `log`）、`WireGuard`、`TUN`、802.1Q VLAN、L2 Bridge、および NEON カーネル暗号アクセラレーション（AES / ChaCha20 / Poly1305）を組み込んでいます。

> **注記（`v0.5.0` 破壊的変更）:** 本リリースは **Nerves 2 専用** となり、旧 4.14 カーネルからモノリシック CIP Linux 6.12 カーネル（`f3rp70-linux-bsp`）へ刷新しています。パーティション配置は 1 MiB 整列・`/root` は `f2fs` へ変更されているため、`v0.4.x` からの移行時は SD カードの再書込み（`mix burn` / `complete`）が必要です。

## ハードウェア・機能概要

| 項目 | 仕様 |
| --- | --- |
| CPU | Dual 32-bit ARM Cortex-A9 MPCore @ 866 MHz（VFPv3-D32 / NEON） |
| メモリ | 1 GiB DDR3 SDRAM |
| ストレージ（SD） | 2 スロット: 前面 SD1（`/dev/mmcblk0`, 優先）・内部 SD2（`/dev/mmcblk1`）。どちらのスロットからも無設定で自動起動 |
| ストレージ（オンボード） | QSPI NOR（`/dev/mtd2` 末尾 64 KiB RO）、256 MiB 並列 NOR（`/dev/mtd0`）、バッテリバックアップ SRAM（`/dev/mtd1`） |
| Linux カーネル | [CIP Linux](https://www.cip-project.org/) `6.12.111-cip32` + `rt21`（`PREEMPT_RT`, モノリシック） |
| Rootfs | SquashFS、EROFS、または読み取り専用 ext4 |
| アプリデータ領域 | `/root` に `f2fs`（`/dev/rootdisk0p3`, 初回起動時に自動フォーマット） |
| UART / IEx 端末 | `ttyPS0`（115200 8N1、コンソール専用） |
| Ethernet | Dual 1 Gbps（`eth0`, `eth1`） |
| ネットワーク機能 | `nftables`（`nft`, `log` 含む）、`WireGuard`、`TUN`、802.1Q VLAN、L2 Bridge |
| FA-M3 / PLC バス | `f3rp70-linux-bsp` の常駐 12 ドライバ組込（`/dev/m3*`、横河 Linux 4.14 相当の FA-M3 バックプレーン機能対応） |
| GPIO | 内部専用（`gpiochip0`、外部ピンなし。外部 I/O には `/dev/m3io` を使用） |
| I2C | 内部専用（`/dev/i2c-0`, `/dev/i2c-1`、外部ピンなし） |
| SPI | 内部専用（`spi1.0`、既定未バインド、外部ピンなし） |
| Watchdog | Cadence PS WDT（`nerves_heart`, `NOWAYOUT`）および独立した FA-M3 BIC WDT（`/dev/m3wdt`） |
| RTC | バッテリバックアップ RTC（`/dev/rtc0`, 1970〜2069 年 UTC） |

## 使い方

`mix nerves.new` で生成したプロジェクトの `mix.exs` にある `@all_targets` へ `:f3rp70` を追加し、`deps/0` に `:nerves_system_f3rp70` を追加します：

```elixir
@all_targets [:rpi, :rpi0, :rpi2, :rpi3, :rpi3a, :rpi4, :rpi5, :bbb, :osd32mp1, :x86_64, :grisp2, :mangopi_mq_pro, :f3rp70]

defp deps do
  [
    {:nerves, "~> 2.0 or ~> 2.0.0-dev", runtime: false},
    {:nerves_system_f3rp70, "~> 0.5.0", runtime: false, targets: :f3rp70}
  ]
end
```

本システムでは `BR2_PACKAGE_LIBNL=y` を有効化しているため、`nerves_pack` を含む標準の `mix nerves.new` プロジェクトを `vintage_net_wifi` の除外なしでそのままビルドできます。なお `checksum.exs` は CI リリース添付後に後追い登録されるため、Git タグ直参照（`github: ..., tag: ...`）ではなく公開済みの Hex パッケージからの利用を推奨します。

ビルドしてフルサイズ SD カード（2 GiB 以上推奨、ホストに `fwup >= 1.12.0` が必要）へ書き込みます：

```sh
export MIX_TARGET=f3rp70
mix deps.get
mix firmware
mix burn
```

SD カードを **前面 SD1 スロット**（両スロットに起動可能 SD がある場合は SD1 優先）または **内部 SD2 スロット** へ挿し、シリアルコンソール（`115200 8N1`）を接続すると `ttyPS0` 上で IEx が起動します。U-Boot シリアル番号が未設定の場合は、`eth0` の MAC アドレス下位 6 桁へフォールバックしたホスト名（`nerves-<6-hex>.local`）が自動付与されます。

カスタムシステムの作成、`PREEMPT_RT` の ON/OFF 切替、ローカルでのシステム artifact ビルド手順は [docs/for-developers.ja.md](docs/for-developers.ja.md) を参照してください。

## ネットワーク設定

1 Gbps Ethernet を 2 ポート（`eth0`・`eth1`）搭載しています。片側を静的 IP、もう片側を DHCP とする `:vintage_net` 設定例：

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

モノリシックカーネルには `nftables`（`nft` CLI によるフィルタ・NAT・ポートフォワーディング）、`WireGuard`、`/dev/net/tun`（Tailscale/OpenVPN 用）、802.1Q VLAN、L2 ブリッジ（`ip link add ... type bridge` / `brctl`）も標準組込済みです。

## FA-M3 モジュールと `libm3.so`

[`f3rp70-linux-bsp`](https://github.com/tombo-works/f3rp70-linux-bsp) の常駐 12 ドライバ（`f3rp70-{syshw,sram,rtc,bus,m3sysctl,m3io,m3cpu,m3ras,m3dev,m3wdt,m3mcom,m3flnet}`）はすべてカーネル組込（`=y`）となっており、Erlang VM 起動前に 3 段依存順で自動初期化され、横河公式 Linux 4.14 相当の FA-M3 バックプレーン向けカーネル機能（`/dev/m3sysctl`・`/dev/m3io`・`/dev/m3cpu`・`/dev/m3ras`・`/dev/m3dev`・`/dev/m3wdt`・`/dev/m3mcom`・`/dev/m3flnet`）を公開します。

### ユーザー所有 `libm3.so` の最短配置手順

横河電機のプロプライエタリなユーザー空間ライブラリは本システムへ同梱していません。正規の F3RP70 環境から取得した `libm3.so.1.0.2` と相対シンボリックリンク `libm3.so.1` をアプリの `rootfs_overlay/usr/lib/` へ配置してください：

```text
rootfs_overlay/
└── usr/
    └── lib/
        ├── libm3.so.1.0.2
        └── libm3.so.1 -> libm3.so.1.0.2
```

`LD_LIBRARY_PATH` の設定は不要です。`/dev/m3*` デバイス一覧、ABI 互換仕様、Elixir C NIF / Port からのクロスリンク例は [docs/libm3-compatibility.ja.md](docs/libm3-compatibility.ja.md) を参照してください。

## 2038 年問題（Y2038）対応

Zynq-7000 Cortex-A9 は 32-bit ARM CPU ですが、本システムではコア OS・Erlang/OTP 29 ランタイム（全 33 ELF で 32-bit `time_t` シンボル 0 件、2040 年実機検証済み）・`TARGET_GCC_FLAGS`（`-D_FILE_OFFSET_BITS=64 -D_TIME_BITS=64`）にわたり **64-bit `time_t`（`BR2_TIME_BITS_64=y`）** を有効化し、**1970〜2069 年** 対応のバッテリバックアップ RTC ドライバと組み合わせています。

> **警告（C++ NIF・Rustler NIF 開発時）:** Erlang/OTP 29 ランタイム・コア OS・C NIF は完全に 64-bit `time_t` 対応ですが、Nerves 公式 ARM32 ツールチェーン付属の `libstdc++.so.6` は 32-bit `time_t` でビルドされています。**C++ NIF では `std::chrono::system_clock` や `std::filesystem` の時刻 API を絶対に使わないでください**（POSIX `<time.h>` または Erlang 時刻 API を使用してください）。また **Rustler NIF では `libc` クレートを時刻・`stat`・OS 構造体 FFI に使わないでください**（Rust `std` または Erlang API を使用してください）。ネイティブコードを書く前に必ず **[docs/y2038.ja.md — NIF 開発ガイドライン](docs/y2038.ja.md#nif-開発ガイドライン)** を確認してください。

- **[C/C++・Rustler NIF 開発ガイドライン](docs/y2038.ja.md#nif-開発ガイドライン)**、`libm3.so` ABI 互換性、2038 年以降の起動時 RTC 同期の詳細は [docs/y2038.ja.md](docs/y2038.ja.md) を参照してください。

## Root ファイルシステム形式

Nerves 2 ではアプリの `config/config.exs` で Rootfs 形式を選択できます：

- `:squashfs`（既定）— ホストに `sqfstar`（`squashfs-tools` 4.5 以上）が必要。
- `:erofs` — ホストに `mkfs.erofs`（`erofs-utils` 1.8 以上推奨）が必要。
- `:ext4`（読み取り専用）— ホストに `mkfs.ext4`（`libarchive` 有効の `e2fsprogs` 1.47.1 以上）が必要。

> **注記（Ubuntu 24.04 ホストのツール版制約）:** Ubuntu 24.04 標準の `erofs-utils 1.7.1` には `--tar=f` と `-Efragments,ztailpacking` の組合せで破損する既知の上流バグがあります。Ubuntu 24.04 で `:erofs` を使う場合は、`config/config.exs` で両フラグを外して指定してください：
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
> また Ubuntu 24.04 標準の `e2fsprogs 1.47.0` は `-d <tarball>` に未対応のため、`:ext4` Rootfs を使う場合は `e2fsprogs 1.47.1+` へ更新してください。

## 起動設定と A/B OTA

### 起動スロットと `uEnv.txt` の差し替え

同一イメージのまま **前面 SD1（`/dev/mmcblk0`）・内部 SD2（`/dev/mmcblk1`）のどちらからも設定変更なしで自動起動** できます。工場出荷 QSPI U-Boot が起動元に応じて `${bootenv_drv}`（`0`=SD1, `1`=SD2、両方挿入時は SD1 優先）を自動設定し、`erlinit` が `/dev/rootdisk0`・`/dev/rootdisk0p3` を起動ディスクへ自動リンクします。既定は `bootdelay=0` です。

`fwup.conf` を複製せずに `uEnv.txt`（`bootdelay=2` や独自カーネル引数など）を変更するには、`fwup` が参照する環境変数 `F3RP70_UENV_TXT` を上書きします：

- **コマンド実行時に指定（CLI）:**
  ```sh
  F3RP70_UENV_TXT=config/uEnv.txt mix firmware
  ```
- **プロジェクトに永続設定（`config/config.exs`）:**
  ```elixir
  # config/uEnv.txt を使用
  System.put_env("F3RP70_UENV_TXT", Path.expand("uEnv.txt", __DIR__))
  ```

開発・復旧時に工場出荷 U-Boot プロンプトへ停止するには、起動用 SD カードを抜くか `uEnv.txt` を `bootdelay=2` へ変更してください。

### A/B OTA アップグレード・ファームウェア検証・Watchdog

工場出荷 QSPI U-Boot を無改変のまま維持するため、**MBR スワップ方式の A/B レイアウト** を採用しています：

- 初回書込み（`complete`）時は検証済み（`nerves_fw_validated="1"`）として書き込まれます。
- OTA 更新（`upgrade.a` / `upgrade.b`）は現在スロットが検証済みであることを要求し、新スロットを **未検証（`nerves_fw_validated="0"`）** で書き込みます。
- 新スロット起動後、アプリケーション（または `nerves_hub_link`）が自己診断通過後に `Nerves.Runtime.validate_firmware/0` を呼んで確定するか、異常時は `Nerves.Runtime.revert/0` で前スロットへ戻します。
- **電源断・起動不能時の復旧**: OTA は `uboot-env` 更新後に SD の MBR を書き換える方式であり（工場 QSPI U-Boot に自動ロールバック機能はないため）、この一瞬の隙間での電源断やカーネル起動不良時は、SD カードを抜いてホスト PC で `mix burn` 再書込み（または正常 SD へ差し替え）することで復旧できます。工場 QSPI U-Boot は一切影響を受けません。
- **ハードウェア Watchdog（`CONFIG_WATCHDOG_NOWAYOUT=y`）**: `nerves_heart` が `/dev/watchdog0`（`cdns_wdt`）を開くと停止不可となり、更新が止まると 10 秒以内に強制ハードリセットされます。対話デバッグ中は `:heart.set_cmd("snooze")` で一時猶予できます（[docs/for-developers.ja.md](docs/for-developers.ja.md#watchdog-アーキテクチャ)）。

## 制限事項

- **対応ハードウェア**: 実機検証済みは **F3RP70-2L**（`zynq-f3rp70.dtb`）のみです。`F3RP70-1R` 等その他バリアントは未検証です。
- **工場出荷 QSPI NOR 保護と MTD マップ**: **工場出荷 QSPI NOR フラッシュを絶対に消去・書込みしないでください**。非公開の工場出荷 `BOOT.BIN`（FSBL・FPGA ビットストリーム・工場 U-Boot）および個体 MAC/機種名領域が格納されており、破損すると本体が起動不能になります。Linux からは末尾 64 KiB のみを `/dev/mtd2`（`reserved`・読取専用）として露出し、`CONFIG_MTD_SPI_NOR_SWP_KEEP=y` と `CONFIG_MTD_PARTITIONED_MASTER=n` により先頭 `BOOT.BIN` 領域を非露出に保っています（`/dev/mtd0`＝256 MiB 並列 NOR `user`、`/dev/mtd1`＝7.5 MiB バッテリバックアップ ユーザー SRAM `user sram`）。
- **ブートローダ自動ロールバック非対応**: 工場出荷 QSPI U-Boot 固定＋MBR スワップ方式のため、カーネル起動自体に失敗した場合のブートローダによる自動ロールバックには非対応です（SD カードの再書込みまたは差し替えで復旧してください）。
- **SD カード推奨**: 長期安定運用のため、microSD 変換アダプタを使わないフルサイズ SD カードを推奨します。前面 SD1（`/dev/mmcblk0`, 優先）・内部 SD2（`/dev/mmcblk1`）のどちらからも設定変更なしで自動起動できます。
- **非 RT 検証範囲**: `nerves_defconfig` の 2 行編集で非 RT ビルドも可能ですが（[docs/for-developers.ja.md](docs/for-developers.ja.md)）、実機起動検証は `PREEMPT_RT` 有効版で実施しています。
- **側面 PCI コネクタ（[F3UM13-2N](https://www.yokogawa.co.jp/solutions/products-and-services/control/control-devices/real-time-os-controller/rtos-utility/rtos-multichannel-rs/) 多チャネル RS 通信モジュール向け PCI ホスト）**: 対応意思はありますが、検証用モジュールを入手できていないため現時点では未対応です。対応開発に向けたモジュールの貸与等にご協力いただける場合は、[GitHub Issues](https://github.com/tombo-works/f3rp70-linux-bsp/issues) 等よりご連絡いただけると大変ありがたいです。
- **GPIO / I2C / SPI は内部専用**: F3RP70-2L にはユーザー向け外部ピンヘッダがありません（外部 I/O は `/dev/m3io` 経由の FA-M3 モジュールを使用してください）。`/dev/i2c-1` は前面 LED/COM/MODE コントローラと共用のため意図しない書込みを避けてください。`SPI0`（`spi1.0`, `ykgw,f3rp70-spi-port`）は `spidev` 組込済みですが上流 Linux DT 規約に従い既定未バインドです（必要時のみ `driver_override` でバインドしてください）。

## プロプライエタリバイナリ非同梱

本システムには横河電機のプロプライエタリなユーザー空間ライブラリ・デーモン・ユーティリティ（`libm3.so`、`libert3dgc.so`、`ert3dgsd` 等）を **一切含みません**。`libm3.so` が必要な場合は、正規の F3RP70 環境からご自身の責任で `rootfs_overlay/usr/lib/` へ配置してください。

## ライセンス

下記の製品写真を除き、本リポジトリのコード・設定・ドキュメントは Apache-2.0、GPL-2.0-only、または CC0-1.0 のオープンソースライセンスで提供されます（[LICENSE](LICENSE)、`REUSE.toml`、`LICENSES/` を参照）。`assets/images/F3RP70.png` の F3RP70 製品写真は横河電機株式会社より提供されたものであり（`LicenseRef-Yokogawa-Product-Image`）、すべての権利は横河電機株式会社に帰属します（許諾なく他プロジェクト等へ転用しないでください）。

## 免責事項・商標

- 本プロジェクトは Tombo Works による独立した非公式オープンソースプロジェクトであり、横河電機株式会社（Yokogawa Electric Corporation）による公式製品、公式サポート、提携、または承認を受けたものではありません。本プロジェクトに関する問い合わせを横河電機株式会社へ行わないでください。
- 本ソフトウェアおよびドキュメントは「現状のまま（AS IS）」で提供され、明示または黙示を問わずいかなる保証も行いません。実機・実設備への適用は利用者自身の責任において十分な検証のうえで行ってください。
- 「Yokogawa」「FA-M3」「e-RT3」は横河電機株式会社の商標または登録商標です。「Linux」は Linus Torvalds 氏の登録商標、「Debian」は Software in the Public Interest, Inc. の登録商標です。その他記載されている会社名・製品名は各社の商標または登録商標です。
