# frozen_string_literal: true

require_relative "../../shared_kernel/protocol/cache"
require_relative "templates/cached"
require_relative "templates/engine_new"
require_relative "templates/handler_registry"
require_relative "templates/method_watch"
require_relative "templates/target"
require_relative "templates/tilt_file"

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module Templates
        TARGETS = [
          Target.new(owner: "ERB", method_name: :initialize, hook: EngineNew, on_class: true),
          Target.new(owner: "Erubi::Engine", method_name: :initialize, hook: EngineNew, on_class: true),
          Target.new(owner: "Herb::Engine", method_name: :initialize, hook: EngineNew, on_class: true),
          Target.new(owner: "Tilt::Template", method_name: :read_template_file, hook: TiltFile, on_class: false),
          Target.new(
            owner: "ActionView::Template::Handlers",
            method_name: :register_template_handler,
            hook: HandlerRegistry,
            on_class: false
          ),
        ].freeze
        CACHED = Cached.none
        NAMED = :pym_template_named
        public_constant(:TARGETS, :CACHED)
        private_constant(:NAMED)

        def self.start(directory, separator = File::ALT_SEPARATOR)
          templates = Cached.new(SharedKernel::Protocol::Cache.templates(directory, separator))
          # Removing the constant before setting it again keeps Ruby from
          # warning that it is already initialized.
          remove_const(:CACHED)
          const_set(:CACHED, templates)
          nil
        end

        def self.any?
          CACHED.any?
        end

        def self.text(given, path, way)
          # A Ractor other than the main one can't reach CACHED, so a
          # template that it renders keeps its text.
          return unless given.is_a?(String) && Ractor.current.equal?(Ractor.main)

          # Inside a library that gave the path, an engine is given the text
          # without it.
          CACHED.text(given, path, way) if path || !Thread.current[NAMED]
        end

        def self.named
          # Thread#[] is the current fiber's, as a library's render is.
          fiber = Thread.current
          outer = fiber[NAMED]
          fiber[NAMED] = true
          begin
            yield
          ensure
            fiber[NAMED] = outer
          end
        end

        def self.install(root = Module, targets = TARGETS)
          # A library that loaded before the hooks is hooked now, and one that
          # loads later is hooked as it defines the method, before any of its
          # code can run.
          targets.each { |target| added(target.loaded, target.method_name, targets) }
          root.prepend(MethodWatch)
          nil
        end

        def self.added(mod, method, targets = TARGETS)
          return unless mod

          key = [mod.name, method]
          targets.each { |target| target.hook_into(mod) if target.key == key }
          nil
        end
      end
    end
  end
end
