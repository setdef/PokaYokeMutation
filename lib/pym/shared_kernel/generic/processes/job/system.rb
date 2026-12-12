# frozen_string_literal: true

# A file apart from job.rb, because making a KillOnClose loads Fiddle, and the launcher loads
# job.rb inside the project's bundle, where Bundler refuses a plain require of a Fiddle that the
# bundle doesn't lock. The launcher loads the Fiddle that Ruby installed before it makes its job.
require_relative("../job")

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        module Job
          SYSTEM = { true => Unneeded, false => KillOnClose }[Process.respond_to?(:setpgid)].for_this_process
          public_constant(:SYSTEM)
        end
      end
    end
  end
end
