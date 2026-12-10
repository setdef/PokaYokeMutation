# frozen_string_literal: true

require_relative "collector"

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module FirstRactor
        def self.prepare(ractor_class = Ractor)
          install(ractor_class)
          Collector.new
        end

        def self.install(ractor_class = Ractor)
          ractor_class.singleton_class.prepend(self)
          nil
        end

        def self.unstarted(ractor = Ractor.current)
          # A Ractor other than the main one can't read PROCESS_COLLECTOR, and
          # the main Ractor makes the first Ractor of a process.
          PROCESS_COLLECTOR.unstarted if ractor.equal?(Ractor.main)
        end

        # Ractor.new warns that Ractors are experimental with
        # Kernel#warn(uplevel: 0), which skips frames whose path starts with
        # "<internal:". Compiled under such a path, this new leaves the warning
        # on the project's own line, as Ruby prints it without the runtime. It
        # starts the collector with a direct call to super, so no frame of the
        # runtime's comes between the two. A Ractor.new without a block raises
        # before Ruby warns, so it starts no collector either.
        RubyVM::InstructionSequence.compile(<<~RUBY, "<internal:pym/project_process/runtime/first_ractor>").eval
          module PokaYokeMutation
            module ProjectProcess
              module Runtime
                module FirstRactor
                  def new(*arguments, **options, &block)
                    collector = block && FirstRactor.unstarted
                    collector&.started(super(reply = ::Ractor::Port.new) { |port| Collector.serve(::Ractor, port) }, reply)
                    super
                  end
                end
              end
            end
          end
        RUBY
      end
    end
  end
end
