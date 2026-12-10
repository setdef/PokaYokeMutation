# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/project_process/runtime/loader"

module PokaYokeMutation
  # Checks each template hook on a stand-in for the library it is for, so that
  # the hooks run where coverage counts them and change no library in this
  # process. No template is in the loader's cache here, so each hook passes
  # the text on as it came.
  class TemplatesTest < Minitest::Test
    parallelize_me!

    # An engine that keeps what it was given.
    class Engine
      attr_reader :given

      def initialize(*given, **options, &block)
        @given = [*given, options, block&.call]
      end
    end

    # A library with a method that a hook is for, as Tilt's template reads its
    # file.
    class TiltTemplate
      def read_template_file
        "<%= 1 %>"
      end

      def file
        "/app/views/show.html.erb"
      end
    end

    # A library that a target names, and another that none names.
    Reader = Class.new
    Handler = Class.new
    public_constant(:Handler, :Reader)

    # A constant that holds no module.
    NOT_A_LIBRARY = "ERB"
    public_constant(:NOT_A_LIBRARY)

    # A library that hasn't loaded, whose constant waits to autoload.
    module Waiting
      autoload :Engine, File.join(__dir__, "no_such_file.rb")
    end

    def engine
      Class.new(Engine) { singleton_class.prepend(ProjectProcess::Runtime::Templates::EngineNew) }
    end

    def test_an_engine_gets_its_arguments_as_they_were_given
      made = engine.new("<%= 1 %>", { filename: "/app/views/show.html.erb" }) { :block }

      assert_equal(["<%= 1 %>", { filename: "/app/views/show.html.erb" }, {}, :block], made.given)
    end

    def test_an_engine_gets_its_keywords_as_they_were_given
      assert_equal(["<%= 1 %>", { trim_mode: "-" }, nil], engine.new("<%= 1 %>", trim_mode: "-").given)
    end

    def test_an_engine_gets_a_path_given_as_a_pathname_as_it_was_given
      path = Pathname("/app/views/show.html.erb")

      assert_equal(["<%= 1 %>", { filename: path }, nil], engine.new("<%= 1 %>", filename: path).given)
    end

    def test_a_file_that_a_library_reads_comes_back_as_it_was_read
      reader = Class.new(TiltTemplate) { prepend(ProjectProcess::Runtime::Templates::TiltFile) }

      assert_equal("<%= 1 %>", reader.new.read_template_file)
    end

    def test_a_target_hooks_the_class_or_its_instances_once
      on_class = target("", Module.new).with(on_class: true)
      on_instance = on_class.with(on_class: false)
      made = Class.new
      2.times { [on_class, on_instance].each { |target| target.hook_into(made) } }

      assert_equal([1, 1], [made.singleton_class.ancestors, made.ancestors].map { |list| list.count(on_class.hook) })
    end

    def test_a_target_finds_a_loaded_library_and_never_loads_one
      owners = %w[Engine Waiting::Engine Missing NOT_A_LIBRARY NOT_A_LIBRARY::Engine]
      targets = owners.map { |owner| target("PokaYokeMutation::TemplatesTest::#{owner}") }

      assert_equal([Engine, nil, nil, nil, nil], targets.map(&:loaded))
      assert(Waiting.autoload?(:Engine))
    end

    # A class that inherits a hooked class's hook, as Rails' engines do, is
    # hooked once more by no one.
    def test_a_target_hooks_a_class_that_inherits_its_hook_no_more
      on_class = target("", Module.new).with(on_class: true)
      parent = Class.new
      inheriting = Class.new(parent)
      [parent, inheriting].each { |made| on_class.hook_into(made) }

      assert_equal(1, inheriting.singleton_class.ancestors.count(on_class.hook))
    end

    def target(owner, hook = Module.new)
      ProjectProcess::Runtime::Templates::Target.new(owner:, method_name: :initialize, hook:, on_class: false)
    end

    def test_install_hooks_a_loaded_library_and_watches_for_one_that_loads_later
      loaded = target("PokaYokeMutation::TemplatesTest::Engine")
      root = Module.new
      ProjectProcess::Runtime::Templates.install(root, [target("PokaYokeMutation::TemplatesTest::Missing"), loaded])

      watched = root.include?(ProjectProcess::Runtime::Templates::MethodWatch)

      assert_equal([true, true], [Engine.include?(loaded.hook), watched])
    end

    def test_a_method_is_hooked_only_on_the_library_and_the_method_of_a_target
      loaded = target("PokaYokeMutation::TemplatesTest::Reader")
      [[Reader, :total], [Handler, :initialize], [nil, :initialize], [Reader, :initialize]].each do |mod, method|
        ProjectProcess::Runtime::Templates.added(mod, method, [loaded])
      end

      assert_equal([true, false], [Reader, Handler].map { |mod| mod.include?(loaded.hook) })
    end

    # A project's method_added, wherever it is in the chain behind the watch,
    # still hears each method.
    def test_the_watch_passes_each_method_on_to_the_method_added_behind_it
      watched = Class.new do
        singleton_class.prepend(ProjectProcess::Runtime::Templates::MethodWatch)
        singleton_class.define_method(:method_added) { |name| (@heard ||= []) << name }
        attr_reader :total
      end

      assert_equal([:total], watched.instance_variable_get(:@heard))
    end

    def test_the_watch_lets_a_library_define_its_methods
      watched = Class.new { singleton_class.prepend(ProjectProcess::Runtime::Templates::MethodWatch) }
      watched.define_method(:total) { 1 }
      watched.define_method(:initialize) { nil }

      assert_equal([true, true], [watched.method_defined?(:total), watched.private_method_defined?(:initialize)])
    end
  end
end
