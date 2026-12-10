# frozen_string_literal: true

require "English"
require_relative("../../shared_kernel/generic/project_paths/file_name")
require_relative("sources/kdl_file")

module PokaYokeMutation
  module Orchestrator
    class Configure
      module Sources
        KDL_FILE = ".config/pym/config.kdl"
        LEFTOVERS = %w[stryker.config.json stryker.config.yml].freeze
        OTHER_FORMATS = %w[.json .yml .yaml].freeze
        HOW_TO_WRITE = "Write the options in KDL, one line for each option, named as its flag is without the --, " \
          "as in test-runner rspec"
        private_constant(:LEFTOVERS, :OTHER_FORMATS, :HOW_TO_WRITE)

        class Located < Data.define(:label, :source)
          # @dynamic label, source
        end
        public_constant(:KDL_FILE, :Located)

        def self.locate(root, named = nil)
          named ? named_file(root, named) : default_file(root)
        end

        def self.default_file(root)
          return source_for(root, KDL_FILE) if File.file?(File.expand_path(KDL_FILE, root))

          leftovers = LEFTOVERS.select { |name| File.file?(File.expand_path(name, root)) }
          raise(Error, leftover_refusal(leftovers)) unless leftovers.empty?
        end

        def self.leftover_refusal(names)
          "pym reads configuration only from KDL files, so it doesn't read #{names.join(' or ')}. " \
            "#{HOW_TO_WRITE}, in #{KDL_FILE}."
        end

        def self.named_file(root, named)
          unless File.file?(expanded(root, named))
            shown = SharedKernel::Generic::ProjectPaths::FileName.shown(named)
            raise(Error, "The configuration file #{shown} doesn't exist.")
          end

          source_for(root, named)
        end

        def self.expanded(root, named)
          File.expand_path(named, root)
        rescue ArgumentError
          # A name that starts with ~ and a user that the system doesn't have.
          shown = SharedKernel::Generic::ProjectPaths::FileName.shown(named)
          raise(Error, "The configuration file #{shown} can't be found: #{$ERROR_INFO}.")
        end

        def self.source_for(root, named)
          # The label is for messages, so it is the name as shown.
          label = SharedKernel::Generic::ProjectPaths::FileName.shown(named)
          extension = File.extname(named).downcase
          raise(Error, named_refusal(label, extension)) unless extension == ".kdl"

          Located.new(label:, source: KdlFile.new(File.expand_path(named, root), label:))
        end

        def self.named_refusal(label, extension)
          unless OTHER_FORMATS.include?(extension)
            return "#{label} isn't a KDL file. Name a file whose name ends in .kdl."
          end

          "pym reads configuration only from KDL files, so it doesn't read #{label}. " \
            "#{HOW_TO_WRITE}, in a file whose name ends in .kdl, and name that file with --config-file."
        end
        private_class_method(:default_file, :leftover_refusal, :named_file, :expanded, :source_for, :named_refusal)
      end
    end
  end
end
