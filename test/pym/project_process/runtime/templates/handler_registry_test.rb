# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/project_process/runtime/loader"
require "pym/project_process/runtime/templates/erb_handler"

module PokaYokeMutation
  # Checks the hook on ActionView's registry of handlers, and the wrapper that it
  # puts around the handler for ERB, on stand-ins for ActionView, so that the
  # hooks run where coverage counts them and change no library in this process.
  class TemplatesHandlerRegistryTest < Minitest::Test
    parallelize_me!

    # A registry of handlers, as ActionView's is.
    module Registry
      def handlers
        @handlers ||= {}
      end

      def register_template_handler(*extensions, handler)
        extensions.each { |extension| handlers[extension.to_sym] = handler }
      end
    end

    # A handler, as ActionView's handler for ERB is, which says whether a text
    # without a path would get an instrumented template while it runs.
    class ErbHandler
      def call(template, source)
        "#{template.identifier}: #{source}"
      end

      def handles_encoding?
        true
      end
    end

    # A template, as ActionView gives its handler one.
    Template = Struct.new(:identifier)
    public_constant(:Template)

    def test_a_handler_registered_for_erb_is_wrapped_and_others_are_not
      registry = Object.new.extend(Registry)
      registry.singleton_class.prepend(ProjectProcess::Runtime::Templates::HandlerRegistry)
      handler = ErbHandler.new
      registry.register_template_handler(:erb, handler)
      registry.register_template_handler(:builder, handler)
      classes = registry.handlers.values_at(:erb, :builder)

      assert_equal([ProjectProcess::Runtime::Templates::ErbHandler, ErbHandler], classes.map(&:class))
    end

    def test_a_handler_registered_for_erb_by_the_name_as_a_string_is_wrapped
      registry = Object.new.extend(Registry)
      registry.singleton_class.prepend(ProjectProcess::Runtime::Templates::HandlerRegistry)
      registry.register_template_handler("erb", ErbHandler.new)

      assert_instance_of(ProjectProcess::Runtime::Templates::ErbHandler, registry.handlers[:erb])
    end

    def test_a_wrapped_handler_compiles_the_source_it_was_given_and_answers_as_its_handler
      wrapped = ProjectProcess::Runtime::Templates::ErbHandler.new(ErbHandler.new)
      compiled = wrapped.call(Template.new("/app/views/show.html.erb"), "<%= 1 %>")

      assert_equal(["/app/views/show.html.erb: <%= 1 %>", true], [compiled, wrapped.handles_encoding?])
    end
  end
end
