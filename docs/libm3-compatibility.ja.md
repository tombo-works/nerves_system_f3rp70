# `libm3` 互換契約・FA-M3 利用ガイド（`nerves_system_f3rp70`）

[English](libm3-compatibility.md) | 日本語

`nerves_system_f3rp70` は [`f3rp70-linux-bsp`](https://github.com/tombo-works/f3rp70-linux-bsp) の常駐 12 ドライバをすべてモノリシック CIP Linux 6.12 カーネルへ組み込んでいます（`=y`）。`erlinit` が Erlang VM を起動する前に 3 段依存順で自動初期化が完了し、横河公式 Linux 4.14 の FA-M3 バックプレーン向けカーネル機能と同等水準の `/dev/m3*` ioctl ABI 互換（全 8 デバイス・`libm3.so.1` 全 127 公開 C API）を提供します（側面 PCI コネクタの [F3UM13-2N](https://www.yokogawa.co.jp/solutions/products-and-services/control/control-devices/real-time-os-controller/rtos-utility/rtos-multichannel-rs/) 多チャネル RS 通信モジュール向け PCI ホストのみ検証機材未入手のため未対応）。

> **注意**: 横河電機のプロプライエタリなユーザー空間ライブラリ・ヘッダ・デーモン（`libm3.so.1.0.2`、`libert3dgc.so`、`ert3dgsd` 等）は本システムに **一切含まれません**。正規の F3RP70 環境からご自身の `rootfs_overlay` 経由で配置してください。

## 起動時に公開されるデバイスノード

| デバイスノード | ドライバ（`=y`） | 主な機能 |
| --- | --- | --- |
| `/dev/m3sysctl` | `f3rp70-m3sysctl` | 前面 LED・ロータリ/モードスイッチ・バッテリ/SD 状態・SRAM ログ（`/proc/m3log`） |
| `/dev/m3io` | `f3rp70-m3io` | FA-M3 I/O モジュール読書き・割込み・レジスタ・DMA バースト・SRAM バックアップ/復元 |
| `/dev/m3cpu` | `f3rp70-m3cpu` | CPU 構成・他 CPU シグナル・共有通信領域・M コマンドクライアント |
| `/dev/m3dev` | `f3rp70-m3dev` | 内部 RAM/SRAM デバイス・共有/共通デバイス・リンクデバイス（`L`/`W`） |
| `/dev/m3ras` | `f3rp70-m3ras` | 電源断/電池低下/過熱イベント・LR/CPU チェック・ハードリセット・FAIL 接点 |
| `/dev/m3wdt` | `f3rp70-m3wdt` | FA-M3 BIC ウォッチドッグ（`RESET` / `HALT` / `SIG`、`CLOSESTOP`、probe 時無効） |
| `/dev/m3mcom` | `f3rp70-m3mcom` | CPU 間 M コマンド受信サーバ（`/proc/m3mcom`） |
| `/dev/m3flnet` | `f3rp70-m3flnet` | FL-net（`F3LX02-2N`）サイクリックリフレッシュ・メッセージ通信（`/proc/m3flnet`） |

Nerves では `devtmpfs` が自動マウントされ、`erlinit` 配下で BEAM が `root` 実行されるため、Elixir NIF および Port から直ちに全 `/dev/m3*` へアクセスできます。

## `rootfs_overlay` 経由での `libm3.so` 配置手順

正規環境から取得した `libm3.so.1.0.2` とその `SONAME` 相対シンボリックリンクを、アプリケーションの `rootfs_overlay/usr/lib/` へ配置します：

```text
rootfs_overlay/
└── usr/
    └── lib/
        ├── libm3.so.1.0.2
        └── libm3.so.1 -> libm3.so.1.0.2
```

- **`config/config.exs` の `rootfs_overlay` 有効化**: `config :nerves, :firmware, rootfs_overlay: "rootfs_overlay"` が設定されていることを確認してください。
- **`LD_LIBRARY_PATH` 不要**: glibc の動的リンカは既定で `/lib` と `/usr/lib` を探索するため、`RPATH` や `LD_LIBRARY_PATH` なしで `libm3.so.1` リンク済み C Port・Elixir NIF が自動ロードします。
- **`libm3.so.1` シンボリックリンクを維持**: Nerves は起動時に `ldconfig` を実行しません。`rootfs_overlay/usr/lib/` に相対シンボリックリンク `libm3.so.1 -> libm3.so.1.0.2` を必ず残してください。

## Elixir C NIF / Port からのクロスリンク例

`elixir_make` 等を用いて `libm3.so` へリンクする C NIF / Port をビルドする場合、`TARGET_GCC_FLAGS`（NEON および 64-bit `time_t` 有効化）を保持したまま `rootfs_overlay/usr/lib` と手元のヘッダディレクトリを指定します：

```makefile
M3_INCLUDE_DIR ?= $(CURDIR)/c_src/yokogawa_include
M3_LIB_DIR     ?= $(NERVES_APP)/rootfs_overlay/usr/lib

CFLAGS  += -I$(M3_INCLUDE_DIR)
LDFLAGS += -L$(M3_LIB_DIR) -l:libm3.so.1
```

`libm3.so.1` はロード時の共有ライブラリコンストラクタで `/dev/m3*`（`/dev/m3wdt` を除く）を `open()` しますが、モノリシック `=y` 組込により `:erlang.load_nif/2` 実行時点ではすでに全 12 ドライバの初期化が完了していることが保証されます。

## ABI・Y2038 互換上の注意点

- **ARM32 little-endian ABI と独自 errno**: 全 `/dev/m3*` ioctl レイアウト、SysV IPC 割込み通知（`CONFIG_SYSVIPC=y`, `f3rp70_do_msgsnd()`）、8 MiB SRAM 領域分割、サブシステム独自負値 errno（157〜460 帯）を維持しています。
- **Y2038 互換性**: 静的 ABI 監査および実機検証により、`libm3.so.1.0.2` は `time_t` / `stat` 依存シンボルを一切持たず、2038 年以降も 64-bit `time_t` の Elixir NIF および C バイナリから無改変で動作することを確認済みです。詳細は [docs/y2038.ja.md](y2038.ja.md#横河プロプライエタリライブラリ) および [NIF 開発ガイドライン](y2038.ja.md#nif-開発ガイドライン) を参照してください。
