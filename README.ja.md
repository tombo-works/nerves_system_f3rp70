# Yokogawa F3RP70 (Y2038 対応)

[![Hex version](https://img.shields.io/hexpm/v/nerves_system_f3rp70.svg "Hex version")](https://hex.pm/packages/nerves_system_f3rp70)
[![HexDocs](https://img.shields.io/badge/hex-docs-lightgreen.svg)](https://hexdocs.pm/nerves_system_f3rp70/)
[![License](https://img.shields.io/hexpm/l/nerves_system_f3rp70.svg)](LICENSE)
[![CI](https://github.com/tombo-works/nerves_system_f3rp70/actions/workflows/ci.yaml/badge.svg)](https://github.com/tombo-works/nerves_system_f3rp70/actions/workflows/ci.yaml)

[English](README.md) | 日本語

横河電機 **e-RT3 F3RP70-2L** 産業用 PLC CPU モジュール向けの **Nerves 2** ベースシステムです
（[e-RT3 製品ページ（OS フリー CPU モジュール）](https://www.yokogawa.com/solutions/products-platforms/control-system/ert3-embedded-controller/ert3-products/ert3-products-cpu/)）。

![F3RP70 image](assets/images/F3RP70.png)
<br><sup>[Image is provided by Yokogawa Electric Corporation](https://www.yokogawa.com/)</sup>

主な特長:

- **CIP Linux 6.12 LTS（`PREEMPT_RT`）**: [Civil Infrastructure Platform (CIP)](https://www.cip-project.org/) の長期サポート Linux 6.12 カーネルをベースとし、既定で `PREEMPT_RT` を有効化しています。
- **横河 FA-M3 モジュール対応**: [`f3rp70-linux-bsp`](https://github.com/tombo-works/f3rp70-linux-bsp) のオープンソース F3RP70 基板・FA-M3 バスドライバ全 12 本をカーネル組込（`=y`）で収録（`/dev/m3*`、光増設サブユニット `F3LR01-0N` 対応）。ユーザー配置の `libm3.so` との互換動作を実機確認済みです。
- **2038 年問題（Y2038）対応**: 32-bit ARM ユーザー空間・Erlang/OTP 29 ランタイム・C NIF・バッテリバックアップ RTC（1970〜2069 年）にわたり 64-bit `time_t`（`BR2_TIME_BITS_64=y`）を有効化しています。詳細は [docs/y2038.ja.md](docs/y2038.ja.md) を参照してください。
- **非破壊 SD 起動 ＆ A/B OTA**: 工場出荷 QSPI U-Boot を一切改変しません。SD カードを挿せば A/B OTA 対応の Nerves 2 が起動し、抜けば工場出荷プロンプトへ戻ります。
- **産業ネットワーク機能を標準装備**: Dual 1 Gbps Ethernet に加え、`nftables`（`nft` によるファイアウォール / NAT / ポートフォワーディング）、`WireGuard`、`TUN`、802.1Q VLAN、L2 Bridge を組み込んでいます。

> **注記（`v0.5.0` 破壊的変更）:** 本リリースは **Nerves 2 専用** となり、旧 4.14 カーネルからモノリシック CIP Linux 6.12 カーネル（`f3rp70-linux-bsp`）へ刷新しています。パーティション配置は 1 MiB 整列・`/root` は `f2fs` へ変更されているため、`v0.4.x` からの移行時は SD カードの再書込み（`mix burn` / `complete`）が必要です。

## ハードウェア・機能概要

| 項目 | 仕様 |
| --- | --- |
| CPU | Dual 32-bit ARM Cortex-A9 MPCore @ 866 MHz（VFPv3-D32 / NEON） |
| メモリ | 1 GiB DDR3 SDRAM |
| ストレージ（SD） | 2 スロット: 前面 SD1（`/dev/mmcblk0`, 既定起動）・内部 SD2（`/dev/mmcblk1`, データ用） |
| ストレージ（オンボード） | QSPI NOR、256 MiB 並列 NOR、バッテリバックアップ SRAM |
| Linux カーネル | [CIP Linux](https://www.cip-project.org/) `6.12.111-cip32` + `rt21`（`PREEMPT_RT`, モノリシック） |
| Rootfs | SquashFS、EROFS、または読み取り専用 ext4 |
| アプリデータ領域 | `/root` に `f2fs`（`/dev/mmcblk0p3`, 初回起動時に自動フォーマット） |
| UART / IEx 端末 | `ttyPS0`（115200 8N1、コンソール専用） |
| Ethernet | Dual 1 Gbps（`eth0`, `eth1`） |
| ネットワーク機能 | `nftables`（`nft`）、`WireGuard`、`TUN`、802.1Q VLAN、L2 Bridge |
| FA-M3 / PLC バス | `f3rp70-linux-bsp` の常駐 12 ドライバ組込（`/dev/m3*`、`F3LR01-0N` 光増設サブユニット対応） |
| GPIO | 内部専用（`gpiochip0`、外部ピンなし。外部 I/O には `/dev/m3io` を使用） |
| I2C | 内部専用（`/dev/i2c-0`, `/dev/i2c-1`、外部ピンなし） |
| SPI | 内部専用（`spi1.0`、既定未バインド、外部ピンなし） |
| Watchdog | Cadence PS WDT（`nerves_heart`, `NOWAYOUT`）および独立した FA-M3 BIC WDT（`/dev/m3wdt`） |
| RTC | バッテリバックアップ RTC（`/dev/rtc0`, 1970〜2069 年） |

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

本システムでは `BR2_PACKAGE_LIBNL=y` を有効化しているため、`nerves_pack` を含む標準の `mix nerves.new` プロジェクトを `vintage_net_wifi` の除外なしでそのままビルドできます。

ビルドしてフルサイズ SD カード（2 GiB 以上推奨）へ書き込みます：

```sh
export MIX_TARGET=f3rp70
mix deps.get
mix firmware
mix burn
```

SD カードを **前面 SD1 スロット** へ挿し、シリアルコンソール（`115200 8N1`）を接続すると `ttyPS0` 上で IEx が起動します。U-Boot シリアル番号が未設定の場合は、`eth0` の MAC アドレス下位 6 桁へフォールバックしたホスト名（`nerves-<6-hex>.local`）が自動付与されます。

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

[`f3rp70-linux-bsp`](https://github.com/tombo-works/f3rp70-linux-bsp) の常駐 12 ドライバ（`f3rp70-{syshw,sram,rtc,bus,m3sysctl,m3io,m3cpu,m3ras,m3dev,m3wdt,m3mcom,m3flnet}`）はすべてカーネル組込（`=y`）となっており、Erlang VM 起動前に 3 段依存順で自動初期化され（`F3LR01-0N` 光増設サブユニットの起動時検出・実行時ホットアドにも対応）、`/dev/m3sysctl`・`/dev/m3io`・`/dev/m3cpu`・`/dev/m3ras`・`/dev/m3dev`・`/dev/m3wdt`・`/dev/m3mcom`・`/dev/m3flnet` を公開します。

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

既定では **前面 SD1（`/dev/mmcblk0`）** から `bootdelay=0` で起動し、内部 SD2（`/dev/mmcblk1`）をアプリデータ用途に空けています。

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

開発・復旧時に工場出荷 U-Boot プロンプトへ停止するには、前面 SD カードを抜くか `uEnv.txt` を `bootdelay=2` へ変更してください。

スロットを逆転して **内部 SD2（`/dev/mmcblk1`）** から起動したい場合は、アプリ側で次の 4 点をすべて上書きしてください：

1. `uEnv.txt`（`F3RP70_UENV_TXT` 経由）: `boot_mmc=0` を `boot_mmc=1` へ変更。
2. `fwup` 変数: `NERVES_FW_DEVPATH=/dev/mmcblk1` および `NERVES_FW_APPLICATION_PART0_DEVPATH=/dev/mmcblk1p3` を設定。
3. `rootfs_overlay/etc/erlinit.config`: `/root` のマウント元を `/dev/mmcblk1p3` へ変更。
4. `rootfs_overlay/etc/fw_env.config`: 対象デバイスを `/dev/mmcblk1` へ変更。

### A/B OTA アップグレードとファームウェア検証

工場出荷 QSPI U-Boot を無改変のまま維持するため、**MBR スワップ方式の A/B レイアウト** を採用しています：

- 初回書込み（`complete`）時は検証済み（`nerves_fw_validated="1"`）として書き込まれます。
- OTA 更新（`upgrade.a` / `upgrade.b`）は現在スロットが検証済みであることを要求し、新スロットを **未検証（`nerves_fw_validated="0"`）** で書き込みます。
- 新スロット起動後、アプリケーション（または `nerves_hub_link`）が自己診断通過後に `Nerves.Runtime.validate_firmware/0` を呼んで確定するか、異常時は `Nerves.Runtime.revert/0` で前スロットへ戻します。

## 制限事項

- **対応ハードウェア**: 実機検証済みは **F3RP70-2L**（`zynq-f3rp70.dtb`）のみです。`F3RP70-1R` 等その他バリアントは未検証です。
- **ブートローダ自動ロールバック非対応**: 工場出荷 QSPI U-Boot 固定＋MBR スワップ方式のため、カーネル起動自体に失敗した場合のブートローダによる自動ロールバックには非対応です。
- **SD カード推奨**: 長期安定運用のため、microSD 変換アダプタを使わないフルサイズ SD カードを推奨します。既定起動スロットは前面 SD1（`/dev/mmcblk0`）です。
- **非 RT 検証範囲**: `nerves_defconfig` の 2 行編集で非 RT ビルドも可能ですが（[docs/for-developers.ja.md](docs/for-developers.ja.md)）、実機起動検証は `PREEMPT_RT` 有効版で実施しています。
- **GPIO / I2C / SPI は内部専用**: F3RP70-2L にはユーザー向け外部ピンヘッダがありません（外部 I/O は `/dev/m3io` 経由の FA-M3 モジュールを使用してください）。`/dev/i2c-1` は前面 LED/COM/MODE コントローラと共用のため意図しない書込みを避けてください。`SPI0`（`spi1.0`, `ykgw,f3rp70-spi-port`）は `spidev` 組込済みですが上流 Linux DT 規約に従い既定未バインドです（必要時のみ `driver_override` でバインドしてください）。

## プロプライエタリバイナリ非同梱

本システムには横河電機のプロプライエタリなユーザー空間ライブラリ・デーモン・ユーティリティ（`libm3.so`、`libert3dgc.so`、`ert3dgsd` 等）を **一切含みません**。`libm3.so` が必要な場合は、正規の F3RP70 環境からご自身の責任で `rootfs_overlay/usr/lib/` へ配置してください。

## ライセンス

本リポジトリは Apache-2.0、GPL-2.0-only、CC0-1.0 のオープンソースコンポーネントのみを含みます（[LICENSE](LICENSE)、`REUSE.toml`、`LICENSES/` を参照）。`assets/images/F3RP70.png` の F3RP70 製品写真は横河電機株式会社より提供されたものであり、すべての権利は横河電機株式会社に帰属します。

## 免責事項・商標

- 本プロジェクトは Tombo Works による独立した非公式オープンソースプロジェクトであり、横河電機株式会社（Yokogawa Electric Corporation）による公式製品、公式サポート、提携、または承認を受けたものではありません。本プロジェクトに関する問い合わせを横河電機株式会社へ行わないでください。
- 本ソフトウェアおよびドキュメントは「現状のまま（AS IS）」で提供され、明示または黙示を問わずいかなる保証も行いません。実機・実設備への適用は利用者自身の責任において十分な検証のうえで行ってください。
- 「Yokogawa」「FA-M3」「e-RT3」は横河電機株式会社の商標または登録商標です。「Linux」は Linus Torvalds 氏の登録商標、「Debian」は Software in the Public Interest, Inc. の登録商標です。その他記載されている会社名・製品名は各社の商標または登録商標です。
