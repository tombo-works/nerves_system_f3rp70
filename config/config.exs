# SPDX-FileCopyrightText: None
#
# SPDX-License-Identifier: CC0-1.0

import Config

# Enable the Nerves integration with Mix (skip for :docs so ExDoc builds without downloading artifacts)
if config_env() != :docs do
  Application.start(:nerves_bootstrap)
end
