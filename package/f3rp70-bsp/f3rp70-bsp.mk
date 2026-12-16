# SPDX-FileCopyrightText: 2026 Tombo Works
# SPDX-License-Identifier: GPL-2.0-only
################################################################################
#
# host-f3rp70-bsp
#
################################################################################

# Local development staging: consumes the sibling ../f3rp70-linux-bsp repository.
# Switch to a versioned GitHub release tarball + f3rp70-bsp.hash when publishing.
HOST_F3RP70_BSP_VERSION = 0.1.0
HOST_F3RP70_BSP_SITE = $(NERVES_DEFCONFIG_DIR)/../f3rp70-linux-bsp
HOST_F3RP70_BSP_SITE_METHOD = local
HOST_F3RP70_BSP_LICENSE = GPL-2.0-only, GPL-2.0-or-later, BSD-2-Clause
HOST_F3RP70_BSP_LICENSE_FILES = LICENSE LICENSES/GPL-2.0-only.txt LICENSES/GPL-2.0-or-later.txt LICENSES/BSD-2-Clause.txt

define HOST_F3RP70_BSP_INSTALL_CMDS
	rm -rf $(HOST_DIR)/share/f3rp70-bsp
	mkdir -p $(HOST_DIR)/share/f3rp70-bsp
	cp -a $(@D)/configs $(@D)/dts $(@D)/drivers $(@D)/patches $(@D)/scripts \
		$(HOST_DIR)/share/f3rp70-bsp/
endef

ifeq ($(BR2_PACKAGE_HOST_F3RP70_BSP),y)
LINUX_PATCH_DEPENDENCIES += host-f3rp70-bsp
LINUX_KCONFIG_DEPENDENCIES += host-f3rp70-bsp
$(LINUX_TARGET_PATCH): host-f3rp70-bsp

define F3RP70_BSP_APPLY_TO_LINUX
	$(HOST_DIR)/share/f3rp70-bsp/scripts/apply-to-kernel.sh $(@D)
endef
LINUX_POST_PATCH_HOOKS += F3RP70_BSP_APPLY_TO_LINUX
endif

$(eval $(host-generic-package))
