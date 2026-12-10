# frozen_string_literal: true

require_relative "../../../shared_kernel/generic/project_paths/file_name"

module PokaYokeMutation
  module ProjectProcess
    module TestRunners
      class RSpecRunner
        module Options
          DEFAULT_PATH = "spec"
          NO_EXTRA_FILES = "**{,/*/**}/*_spec.rb"
          private_constant(:DEFAULT_PATH, :NO_EXTRA_FILES)

          def self.read(args, files = nil)
            options = ::RSpec::Core::ConfigurationOptions.new(args)
            for_a_run(options.options, files)
            options
          end

          def self.for_a_run(settings, files)
            # RSpec opens a formatter's --out file when it configures the
            # formatter, which would empty a file of the project's.
            settings.delete(:formatters)
            # A dry run reports every example passed without running it.
            settings[:dry_run] = false
            files ? choose(settings, files) : default_path(settings)
          end
          private_class_method(:for_a_run)

          def self.choose(settings, files)
            folder = files.find { |file| File.directory?(file) }
            if folder
              raise(LoadError, "cannot load such file -- #{SharedKernel::Generic::ProjectPaths::FileName.shown(folder)}")
            end

            settings[:files_or_directories_to_run] = files
            settings[:pattern] = NO_EXTRA_FILES
          end
          private_class_method(:choose)

          def self.default_path(settings)
            # The rspec command adds the default path itself, and RSpec adds it
            # for no other program.
            files = settings[:files_or_directories_to_run]
            files << settings.fetch(:default_path, DEFAULT_PATH) if files.empty?
          end
          private_class_method(:default_path)
        end
      end
    end
  end
end
