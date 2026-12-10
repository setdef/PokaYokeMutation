# frozen_string_literal: true

require "English"
require_relative "bundle_setup_error"

module PokaYokeMutation
  module ProjectProcess
    module Bundle
      VARIABLE = "BUNDLE_GEMFILE"
      GEMFILES = %w[gems.rb Gemfile].freeze
      private_constant(:GEMFILES, :VARIABLE)

      def self.set_up(environment = ENV, folder = Dir.pwd, loader = Kernel)
        # A project with no Gemfile gets none of Bundler: its setup patches
        # RubyGems and defines Bundler, which libraries take as a sign of a
        # bundle.
        loader.require("bundler/setup") if gemfile?(environment, folder)
        nil
      rescue StandardError, ScriptError, SystemExit
        # What Bundler raises for the Gemfile is the project's to fix, but the process can't report
        # it here: the runtime that writes its lines loads after this, and only inside a bundle that
        # works. The failure is kept for the process to report.
        BundleSetupError.raised(_ = $ERROR_INFO)
      end

      def self.gemfile?(environment, folder)
        given = environment[VARIABLE]
        return true if given && !given.empty?

        folders(File.expand_path(folder)).any? { |directory| holds?(directory) }
      end

      def self.folders(start)
        # Bundler's search: the folder, then each folder above it, to the root.
        Enumerator.produce(start) do |directory|
          parent = File.dirname(directory)
          raise(StopIteration) if parent == directory

          parent
        end
      end

      def self.holds?(directory)
        GEMFILES.any? { |name| File.file?(File.join(directory, name)) }
      end
      private_class_method(:folders, :gemfile?, :holds?)
    end
  end
end
