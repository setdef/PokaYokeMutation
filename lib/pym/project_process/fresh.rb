# frozen_string_literal: true

require "json"
require_relative "../shared_kernel/protocol/active_red_rabbit_variable"
require_relative "../shared_kernel/protocol/run_messages/error"
require_relative "finisher"
require_relative "fresh_details"
require_relative "fresh_start"
require_relative "fresh_works"
require_relative "run_report"
require_relative "runtime/green_rabbit_test_poka_yokes"

module PokaYokeMutation
  module ProjectProcess
    class Fresh
      OTHER_RED_RABBIT = "The process has %<active>s, from #{SharedKernel::Protocol::ActiveRedRabbitVariable::NAME}, " \
        "and what pym gave it to run, %<run>s, needs %<needed>s.".freeze
      private_constant(:OTHER_RED_RABBIT)

      def self.build(runner, details)
        run, results, groups, reuse = FreshDetails.of(details)
        new(FreshWorks.new(runner:, holder: reuse.holder), run, results, FreshStart.new(groups))
      end

      def initialize(works, run_path, results_path, start = FreshStart.new)
        @works = works
        @run_path = run_path
        @results_path = results_path
        @start = start
      end

      def call(finisher = Finisher.new, holder = ::PokaYokeMutation::Active, green_rabbit_test = Runtime::GreenRabbitTestPokaYokes)
        # Binary, because a text-mode write on Windows turns each LF into
        # CRLF. The block closes the file when a finisher that returns, such
        # as a test's stand-in, lets it end: Windows can't delete a file
        # that a handle still holds open.
        File.open(@results_path, "wb") do |file|
          report = RunReport.new(file)
          finisher.call(report) do
            @start.call
            checked(work(green_rabbit_test), holder.id).call(report)
          end
        end
      end

      private def work(green_rabbit_test)
        @works.for(File.read(@run_path, encoding: Encoding::UTF_8), green_rabbit_test)
      end

      private def checked(work, active)
        run = work.run
        needed = run.red_rabbit_id
        return work if active == needed

        named = { active: with_active(active), run: JSON.generate(run.relay_key), needed: with_active(needed) }
        raise(SharedKernel::Protocol::RunMessages::Error, format(OTHER_RED_RABBIT, named))
      end

      private def with_active(id)
        id ? "red rabbit #{id} active" : "no red rabbit active"
      end
    end
  end
end
