#!/bin/sh
# SPDX-FileCopyrightText: 2020 Ryota Kinukawa
# SPDX-FileCopyrightText: 2026 Tombo Works
#
# SPDX-License-Identifier: Apache-2.0

set -e

FWUP_CONFIG="$NERVES_DEFCONFIG_DIR/fwup/fwup.conf"

# Run the common post-image processing for nerves
"$BR2_EXTERNAL_NERVES_PATH/board/nerves-common/post-createfs.sh" "$TARGET_DIR" "$FWUP_CONFIG"
