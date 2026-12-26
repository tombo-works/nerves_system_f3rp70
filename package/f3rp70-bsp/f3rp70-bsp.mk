# SPDX-FileCopyrightText: 2026 Tombo Works
# SPDX-License-Identifier: GPL-2.0-only
################################################################################
#
# host-f3rp70-bsp
#
################################################################################

# Consumes the versioned f3rp70-linux-bsp release tarball from GitHub.
# During local development before tagging v$(HOST_F3RP70_BSP_VERSION),
# pre-populate the Buildroot download cache so container builds can resolve it offline:
#   mkdir -p ~/.nerves/dl/f3rp70-bsp
#   git -C ../f3rp70-linux-bsp archive --format=tar.gz \
#     --prefix=f3rp70-bsp-0.1.0-rc.3/ \
#     -o ~/.nerves/dl/f3rp70-bsp/f3rp70-bsp-0.1.0-rc.3.tar.gz HEAD
HOST_F3RP70_BSP_VERSION = 0.1.0-rc.3
HOST_F3RP70_BSP_SITE = $(call github,tombo-works,f3rp70-linux-bsp,v$(HOST_F3RP70_BSP_VERSION))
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
