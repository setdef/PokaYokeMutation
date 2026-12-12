# frozen_string_literal: true

require_relative "../framework_release"
require_relative "../index"
require_relative "chosen_example"
require_relative "formatters"
require_relative "non_example_failure"
require_relative "options"

module PokaYokeMutation
  module ProjectProcess
    module TestRunners
      class RSpecRunner
        class Catalog
          def self.load(root, args, files = nil)
            require_rspec
            groups = ::RSpec.world.example_groups
            defined = groups.dup
            load_specs(args, files)
            new(groups - defined, root, ::RSpec.configuration.loaded_spec_files.to_a)
          end

          attr_reader :loaded_files

          def initialize(groups, root, loaded_files)
            @loaded_files = loaded_files
            @examples = Index.new
            chosen = groups.flat_map { |group| ChosenExample.all_in(group, root) }
            chosen.each { |example| @examples.add(example) }
          end

          def poka_yokes
            @examples.poka_yokes
          end

          def chosen(ids)
            @examples.chosen(ids)
          end

          def self.require_rspec
            # The project's bundle chooses the release of RSpec, so it loads
            # only now, and never with the runtime.
            require("rspec/core")
            FrameworkRelease.rspec.check(::RSpec::Core::Version::STRING)
          end
          private_class_method(:require_rspec)

          def self.load_specs(args, files)
            options = Options.read(args, files)
            formatters = Formatters.taken_from(options.options)
            ::RSpec::Core::Runner.new(options).setup($stderr, $stderr)
            NonExampleFailure.check(NonExampleFailure::LOADING)
            formatters.load
          end
          private_class_method(:load_specs)

          # @dynamic loaded_files
        end
      end
    end
  end
end
