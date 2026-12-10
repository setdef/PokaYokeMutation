# frozen_string_literal: true

require "minitest/autorun"

# Makes Ruby reap every child of this process as it ends, so the process that
# forked a child can't learn how the child ended.
trap("CHLD", "IGNORE")

require "greeter"
