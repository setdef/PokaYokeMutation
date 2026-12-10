# frozen_string_literal: true

require "doubler"
require "minitest/autorun"
require "prism"

# Records, for the test that started the run, the versions of Prism and of
# Minitest that this process loaded.
File.write("gems-seen", [Prism::VERSION, Minitest::VERSION].join("\n"))
