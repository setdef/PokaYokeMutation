# frozen_string_literal: true

require_relative "../shared_kernel/protocol/active_red_rabbit_variable"
require_relative "runtime/active_red_rabbit"
require_relative "runtime/collector"
require_relative "runtime/counting"
require_relative "runtime/first_ractor"
require_relative "runtime/forks/hook"
require_relative "runtime/forks/parent"
require_relative "runtime/hit_count"
require_relative "runtime/hit_counts"
require_relative "runtime/loader"
require_relative "runtime/process_collector"
require_relative "runtime/recorder"
require_relative "runtime/recording"

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      PROCESS_COLLECTOR = ProcessCollector.new
      RECORDER = Recorder.new(PROCESS_COLLECTOR)
      HIT_COUNTS = HitCounts.new
      HIT_COUNT = HitCount.new
      public_constant(:PROCESS_COLLECTOR, :RECORDER, :HIT_COUNTS, :HIT_COUNT)

      def self.start(environment = ENV, namespace = PokaYokeMutation, process_collector = PROCESS_COLLECTOR)
        id = environment.fetch(SharedKernel::Protocol::ActiveRedRabbitVariable::NAME, nil)
        if id
          activate_red_rabbit(Integer(id, 10), namespace, process_collector)
        else
          start_green_rabbit_test(Recording.new(collector: FirstRactor.prepare), namespace, process_collector)
        end
      end

      def self.activate(holder, namespace = PokaYokeMutation)
        # A constant that holds an unshareable object raises
        # Ractor::IsolationError when a Ractor other than the main one reads it.
        # Removing the constant before setting it again keeps Ruby from warning
        # that it is already initialized.
        shareable = Ractor.make_shareable(holder)
        namespace.__send__(:remove_const, :Active) if namespace.const_defined?(:Active, false)
        namespace.const_set(:Active, shareable)
      end

      def self.activate_red_rabbit(id, namespace = PokaYokeMutation, process_collector = PROCESS_COLLECTOR)
        # A forked child can't drain the collector its parent started, and a
        # red rabbit test needs neither hits nor a loading check.
        process_collector.use(nil)
        Loader::EvaluationWatch.stop
        activate(ActiveRedRabbit.new(id:), namespace)
      end

      def self.limit_hits(limit, namespace = PokaYokeMutation)
        HIT_COUNT.restart
        active = namespace.const_get(:Active, false)
        activate(active.with(hit_limit: limit), namespace)
      end

      def self.hits_past(limit)
        HIT_COUNT.count if HIT_COUNT.reached?(limit)
      end

      def self.start_green_rabbit_test(
        holder = Recording.new(collector: Collector.new),
        namespace = PokaYokeMutation,
        process_collector = PROCESS_COLLECTOR
      )
        process_collector.green_rabbit_test_started(holder.collector)
        activate(holder, namespace)
      end

      def self.record_with(holder, namespace = PokaYokeMutation)
        active = namespace.const_get(:Active, false)
        return active if active.instance_of?(holder)

        # The collector stays, because the hits that the project's Ractors made while it loaded
        # went to it.
        activate(holder.new(collector: active.collector), namespace)
      end

      def self.record_forks(folder, recorder = RECORDER, process = Process)
        recorder.record_forks(Forks::Parent.new(folder))
        process.singleton_class.prepend(Forks::Hook.new(recorder))
        nil
      end

      start
    end
  end
end
