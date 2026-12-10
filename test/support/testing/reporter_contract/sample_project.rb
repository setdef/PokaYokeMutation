# frozen_string_literal: true

require_relative("../../../test_helper")
require "fileutils"
require "pym/orchestrator/configure/config"
require "pym/orchestrator/events"
require "pym/shared_kernel/verification/green_rabbit_test_result"
require "pym/shared_kernel/verification/location"
require "pym/shared_kernel/verification/poka_yoke"
require "pym/shared_kernel/verification/poka_yoke_result"
require "pym/shared_kernel/verification/position"
require "tmpdir"

module PokaYokeMutation
  module Testing
    module ReporterContract
      # A project on disk with one source file and one test file. `ReporterContract`
      # runs every reporter against it, and a reporter's own tests use it to build
      # the events they need.
      #
      # The source file, `lib/shop/discount.rb`, holds a line with text that UTF-16
      # counts differently from characters, so a reporter that counts columns in
      # characters places a red rabbit's change wrongly. The test file,
      # `test/shop/discount_test.rb`, holds two poka-yokes.
      module SampleProject
        Location = SharedKernel::Verification::Location
        Position = SharedKernel::Verification::Position
        PokaYokeResult = SharedKernel::Verification::PokaYokeResult
        private_constant(:Location, :Position, :PokaYokeResult)

        SOURCE = <<~RUBY
          class Discount
            def label(total) = "Prix: \u{1F600} €" if total > 100
            def rate(total) = total * 2
          end
        RUBY
        SOURCE_FILE = "lib/shop/discount.rb"
        TEST_FILE = "test/shop/discount_test.rb"
        LABEL_TEST = "DiscountTest#test_label"
        RATE_TEST = "DiscountTest#test_rate"
        public_constant(:SOURCE, :SOURCE_FILE, :TEST_FILE, :LABEL_TEST, :RATE_TEST)

        def self.create
          Dir.mktmpdir { |root| yield(populate(root)) }
        end

        def self.files
          { SOURCE_FILE => SOURCE, TEST_FILE => test_source }
        end

        def self.test_source
          <<~RUBY
            class DiscountTest < Minitest::Test
              def test_label = nil
              def test_rate = nil
            end
          RUBY
        end

        def self.texts_of(root, results)
          names = results.map { |result| result.red_rabbit.file }
          names.uniq.to_h { |name| [name, text_of(root, name)] }
        end

        def self.read(root)
          files.keys.to_h { |name| [name, text_of(root, name)] }
        end

        def self.text_of(root, name)
          File.binread(File.join(root, name)).force_encoding(Encoding::UTF_8)
        end

        def self.config(zone_yellow: 20, zone_red: 40)
          Orchestrator::Configure::Config.new(scope: ["lib/**/*.rb"], test_runner: "minitest", zone_yellow:, zone_red:)
        end

        def self.poka_yokes
          [poka_yoke(LABEL_TEST, 2), poka_yoke(RATE_TEST, 3)]
        end

        def self.green_rabbit_test_completed
          results = poka_yokes.map do |each|
            PokaYokeResult.new(poka_yoke: each, status: "passed", failure_message: nil, duration_ms: 1.0)
          end
          Orchestrator::Events::GreenRabbitTestCompleted.new(
            result: SharedKernel::Verification::GreenRabbitTestResult.new(
              results:, buckets: {}, static_bucket: Array.new(0, 0), files_loaded_in_poka_yokes: %w[], duration_ms: 2.0
            )
          )
        end

        def self.populate(root)
          files.each { |name, text| write(File.join(root, name), text) }
          root
        end

        def self.write(path, text)
          FileUtils.mkdir_p(File.dirname(path))
          File.binwrite(path, text)
        end

        def self.poka_yoke(name, line)
          position = Position.new(line:, column: 3)
          SharedKernel::Verification::PokaYoke.new(
            id: name,
            name: name.split("#").last,
            file: TEST_FILE,
            location: Location.new(start: position, end: Position.new(line:, column: 30))
          )
        end
        private_class_method(:populate, :text_of, :write, :poka_yoke)
      end
    end
  end
end
