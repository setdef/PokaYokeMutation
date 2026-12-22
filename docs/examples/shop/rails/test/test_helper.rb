# frozen_string_literal: true

#--
# SPDX-SnippetBegin
# SPDX-License-Identifier: MIT-0
# SPDX-SnippetCopyrightText: 2026 setdef
#++

ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  # What every poka-yoke of the shop starts with.
  class TestCase
    # Runs the poka-yokes in as many processes as the computer has cores.
    parallelize(workers: :number_of_processors)

    # Loads every fixture of test/fixtures into the database.
    fixtures :all
  end
end
#--
# SPDX-SnippetEnd
#++
