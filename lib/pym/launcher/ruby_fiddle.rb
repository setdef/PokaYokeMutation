# frozen_string_literal: true

module PokaYokeMutation
  class Launcher
    module RubyFiddle
      def self.require_paths(directory = Gem.default_dir)
        fiddles(File.join(directory, "specifications")).max_by(&:version)&.full_require_paths || []
      end

      def self.fiddles(folder)
        specifications = Dir.glob("fiddle-*.gemspec", base: folder)
        loaded = specifications.filter_map { |name| Gem::Specification.load(File.join(folder, name)) }
        loaded.select { |specification| specification.name == "fiddle" }
      end
      private_class_method(:fiddles)

      def self.load(paths = require_paths)
        $LOAD_PATH.unshift(*(paths - $LOAD_PATH))
        verbose = $VERBOSE
        begin
          # Ruby warns when a process inside a bundle loads a bundled gem that the bundle doesn't
          # list, and a project's bundle needn't list Fiddle.
          $VERBOSE = nil
          require("fiddle")
        ensure
          $VERBOSE = verbose
        end
      end
    end
  end
end
