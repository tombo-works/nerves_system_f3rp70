# SPDX-FileCopyrightText: 2020 Ryota Kinukawa
# SPDX-FileCopyrightText: 2026 Tombo Works
#
# SPDX-License-Identifier: Apache-2.0

defmodule NervesSystemF3RP70.MixProject do
  use Mix.Project

  @github_organization "tombo-works"
  @app :nerves_system_f3rp70
  @source_url "https://github.com/#{@github_organization}/#{@app}"
  @version Path.join(__DIR__, "VERSION")
           |> File.read!()
           |> String.trim()

  def project do
    [
      app: @app,
      version: @version,
      elixir: "~> 1.17",
      compilers: Mix.compilers() ++ [:nerves_package],
      nerves_package: nerves_package(),
      description: description(),
      package: package(),
      deps: deps(),
      docs: docs()
    ]
  end

  def application do
    []
  end

  def cli do
    [
      preferred_envs: %{docs: :docs, "hex.build": :docs, "hex.publish": :docs},
      default_target: :target
    ]
  end

  defp nerves_package do
    [
      type: :system,
      artifact_sites: [
        {:github_releases, "#{@github_organization}/#{@app}"}
      ],
      artifact_checksum: true,
      build_runner_opts: build_runner_opts(),
      platform: Nerves.System.BR,
      platform_config: [
        defconfig: "nerves_defconfig"
      ],
      # The :env key adds environment variables to the crosscompile environment
      # for C/C++ NIFs and LLVM-based tooling.
      env: [
        {"TARGET_ARCH", "arm"},
        {"TARGET_CPU", "cortex_a9"},
        {"TARGET_OS", "linux"},
        {"TARGET_ABI", "gnueabihf"},
        {"TARGET_GCC_FLAGS",
         "-mabi=aapcs-linux -mfpu=neon -marm -fstack-protector-strong -mfloat-abi=hard -mcpu=cortex-a9 -fPIE -pie -Wl,-z,now -Wl,-z,relro -D_FILE_OFFSET_BITS=64 -D_TIME_BITS=64"}
      ],
      checksum: source_finger_print_files()
    ]
  end

  defp deps do
    [
      {:nerves, "~> 2.0 or ~> 2.0.0-dev", runtime: false},
      {:nerves_system_br, "1.36.1", runtime: false},
      {:nerves_toolchain_armv7_nerves_linux_gnueabihf, "~> 15.3.0", runtime: false},
      {:nerves_system_linter, "~> 0.4", only: [:dev, :test], runtime: false},
      {:ex_doc, "~> 0.34", only: :docs, runtime: false}
    ]
  end

  defp description do
    """
    Nerves System (Nerves 2 / CIP Linux 6.12) - Yokogawa e-RT3 F3RP70-2L
    """
  end

  defp docs do
    [
      extras: [
        "README.md",
        "docs/libm3-compatibility.md",
        "docs/y2038.md",
        "docs/for-developers.md",
        "README.ja.md",
        "docs/libm3-compatibility.ja.md",
        "docs/y2038.ja.md",
        "docs/for-developers.ja.md",
        "CHANGELOG.md",
        "LICENSE"
      ],
      groups_for_extras: [
        Guides: [
          "README.md",
          "docs/libm3-compatibility.md",
          "docs/y2038.md",
          "docs/for-developers.md"
        ],
        "日本語ガイド (Japanese)": [
          "README.ja.md",
          "docs/libm3-compatibility.ja.md",
          "docs/y2038.ja.md",
          "docs/for-developers.ja.md"
        ],
        "Release & License": [
          "CHANGELOG.md",
          "LICENSE"
        ]
      ],
      main: "readme",
      assets: %{"assets" => "assets"},
      source_ref: "v#{@version}",
      source_url: @source_url,
      skip_undefined_reference_warnings_on: ["CHANGELOG.md"]
    ]
  end

  defp package do
    [
      files: package_files(),
      licenses: ["Apache-2.0", "GPL-2.0-only", "GPL-2.0-or-later"],
      links: %{"GitHub" => @source_url}
    ]
  end

  defp source_finger_print_files do
    [
      "Config.in",
      "boot",
      "config/config.exs",
      "external.mk",
      "fwup",
      "linux",
      "mix.exs",
      "nerves_defconfig",
      "package",
      "rootfs_overlay",
      "scripts"
    ]
  end

  defp package_files do
    [
      "CHANGELOG.md",
      "LICENSE",
      "LICENSES/*",
      "README.ja.md",
      "README.md",
      "REUSE.toml",
      "VERSION",
      "checksum.exs",
      "docs"
    ] ++ source_finger_print_files()
  end

  defp build_runner_opts() do
    # Download source files first to get download errors right away.
    [make_args: primary_site() ++ ["source", "all", "legal-info"]]
  end

  defp primary_site() do
    case System.get_env("BR2_PRIMARY_SITE") do
      nil -> []
      primary_site -> ["BR2_PRIMARY_SITE=#{primary_site}"]
    end
  end
end
