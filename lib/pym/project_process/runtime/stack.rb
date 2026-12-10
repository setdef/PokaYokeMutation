# frozen_string_literal: true

require_relative "../../shared_kernel/protocol/cache/path_key"

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module Stack
        TOP_LEVEL_LABELS = Ractor.make_shareable(Set["<compiled>", "<top (required)>", "<main>"])
        private_constant(:TOP_LEVEL_LABELS)

        def self.loading?(paths, separator = File::ALT_SEPARATOR)
          # The whole stack, because caller_locations(1, n) misses a top-level frame deeper than n.
          # The path is read before the label, which costs about three times as much on Ruby 3.4 and
          # 4.0. The label counts too, because a method that the file defines, and a C method that
          # one of them calls, such as Array#each, report the file's path as well. A path with a
          # byte beyond ASCII is tagged as the keys are, because under the C locale Ruby tags it
          # US-ASCII or binary, and a Hash finds a key only in the same encoding. A path of ASCII
          # bytes finds its key whatever its tag (string.c: rb_str_hash_cmp, rb_str_comparable,
          # str_do_hash), so it isn't copied.
          Thread.each_caller_location do |location|
            path = location.absolute_path
            if path && (separator || (path.encoding != Encoding::UTF_8 && !path.ascii_only?))
              path = SharedKernel::Protocol::Cache::PathKey.of(path, separator)
            end
            return true if paths.include?(path) && TOP_LEVEL_LABELS.include?(location.label)
          end
          false
        end
      end
    end
  end
end
