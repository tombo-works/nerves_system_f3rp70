#!/bin/sh
# SPDX-FileCopyrightText: 2020 Ryota Kinukawa
# SPDX-FileCopyrightText: 2026 Tombo Works
#
# SPDX-License-Identifier: Apache-2.0

set -e

# Copy fwup includes to the images directory before compiling ops.fw
cp -rf "$NERVES_DEFCONFIG_DIR/fwup/fwup_include" "$BINARIES_DIR"

# Create the fwup ops script for handling runtime SD card operations
mkdir -p "$TARGET_DIR/usr/share/fwup"
NERVES_SDK_IMAGES="$BINARIES_DIR" "$HOST_DIR/usr/bin/fwup" \
    -c -f "$NERVES_DEFCONFIG_DIR/fwup/fwup-ops.conf" \
    -o "$TARGET_DIR/usr/share/fwup/ops.fw"
ln -sf ops.fw "$TARGET_DIR/usr/share/fwup/revert.fw"
