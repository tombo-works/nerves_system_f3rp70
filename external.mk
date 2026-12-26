# SPDX-FileCopyrightText: 2026 Tombo Works
# SPDX-License-Identifier: Apache-2.0

# Include system-specific packages
include $(sort $(wildcard $(NERVES_DEFCONFIG_DIR)/package/*/*.mk))
