# frozen_string_literal: true

require_relative "cli"

exit(Logsum.run(ARGV, Logsum.real_streams))
