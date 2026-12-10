# frozen_string_literal: true

require "doubler"
require "minitest/autorun"
require "pym_locked_fixture"

# Records, for the test that started the run, the version of the fixture gem
# that this process loaded.
File.write("fixture-seen", PymLockedFixture::VERSION)
