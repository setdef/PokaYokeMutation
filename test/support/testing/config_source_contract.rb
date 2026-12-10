# frozen_string_literal: true

require_relative("../../test_helper")
require "pym/orchestrator/configure/error"
require "pym/orchestrator/configure/settings"
require "tmpdir"

module PokaYokeMutation
  module Testing
    # The tests that every adapter of the `PokaYokeMutation::Orchestrator::_ConfigSource` port passes. A
    # test class includes it and defines `source_under_test(path)`, the adapter
    # built to read the file at `path`; `format_text(options)`, the text in the
    # adapter's format of a file that holds `options`, nested hashes keyed by
    # the options' names; and `malformed_text`, text that is not valid in the
    # format.
    #
    # The contract holds that an adapter reads the entries of its file, from
    # which Configure makes one setting for each option, named and valued as
    # the file gives it, that the settings' origin is the file, that it reads
    # nothing from a file that doesn't exist, and that it raises
    # `PokaYokeMutation::Orchestrator::Configure::Error`, with the file's path in the message, for text
    # that is malformed.
    module ConfigSourceContract
      OPTIONS = {
        scope: ["lib/**/*.rb"],
        concurrency: 2,
        timeoutFactor: 1.5,
        allowEmpty: true,
        zone: { yellow: 10 },
        andon: nil,
        permit: ["StringLiteral"],
      }.freeze
      SETTINGS = [
        ["scope", ["lib/**/*.rb"]],
        ["concurrency", 2],
        ["timeoutFactor", 1.5],
        ["allowEmpty", true],
        ["zone.yellow", 10],
        ["andon", nil],
        ["permit", ["StringLiteral"]],
      ].freeze
      private_constant(:OPTIONS, :SETTINGS)

      def test_reads_one_setting_for_each_option_of_its_file
        with_source(format_text(OPTIONS)) do |source, _path|
          settings = Orchestrator::Configure::Settings.from_file(source.read, source.origin)

          assert_equal(SETTINGS, settings.map { |setting| [setting.name, setting.value] })
        end
      end

      def test_the_origin_of_its_settings_is_its_file
        with_source(format_text(OPTIONS)) { |source, path| assert_equal(path, source.origin.label) }
      end

      def test_reads_nothing_from_a_file_that_does_not_exist
        Dir.mktmpdir { |dir| assert_nil(source_under_test(File.join(dir, "missing")).read) }
      end

      def test_refuses_text_that_is_malformed_and_names_its_file
        assert_refused_naming_its_file(malformed_text)
      end

      private def assert_refused_naming_its_file(text)
        with_source(text) do |source, path|
          error = assert_raises(Orchestrator::Configure::Error) { source.read }
          assert_includes(error.message, path)
        end
      end

      private def with_source(text)
        Dir.mktmpdir do |dir|
          path = File.join(dir, "pym.config")
          File.write(path, text)
          yield(source_under_test(path), path)
        end
      end
    end
  end
end
