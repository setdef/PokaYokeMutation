# frozen_string_literal: true

#--
# SPDX-SnippetBegin
# SPDX-License-Identifier: MIT-0
# SPDX-SnippetCopyrightText: 2026 setdef
#++

require_relative "boot"

require "rails"

require "action_controller/railtie"
require "action_view/railtie"
require "active_record/railtie"
require "rails/test_unit/railtie"

module Shop
  # Acme's shop, as a Rails app.
  class Application < Rails::Application
    config.load_defaults(8.1)
    config.eager_load = false
  end
end
#--
# SPDX-SnippetEnd
#++
