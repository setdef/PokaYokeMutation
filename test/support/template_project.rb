# frozen_string_literal: true

require_relative("../test_helper")
require "pym/shared_kernel/protocol/cache"
require "pym/shared_kernel/protocol/cache/template_text"
require "tmpdir"

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("runtime_process")

module PokaYokeMutation
  # What the tests of the template hooks in processes of their own share: a
  # folder of templates, the cache of their instrumented templates, and the
  # start of a program that installs the loader before any library that
  # renders a template loads.
  module ::TemplateProject
    include RuntimeProcess

    # A template whose one tag gives :original, and the same template with
    # red rabbit 1 behind a switch that gives :mutant instead.
    TEXT = "<p><%= :original %></p>\n"
    INSTRUMENTED = "<p><%= (::PokaYokeMutation::Active.id == 1 ? (:mutant) : " \
      "(::PokaYokeMutation::Active.hit(1); (:original))) %></p>\n"
    public_constant(:INSTRUMENTED, :TEXT)

    def folders
      @folders ||= []
    end

    def teardown
      folders.each { |folder| FileUtils.remove_entry(folder) }
    end

    def folder
      Dir.mktmpdir.tap { |made| folders << made }
    end

    # Writes each template's text to a new folder, and its instrumented
    # template, from the text with each :original that the instrumented text
    # holds, to the cache. Returns the folder and the cache.
    def templates(texts, selected = texts.keys)
      views = folder
      texts.each { |name, text| File.binwrite(File.join(views, name.to_s), text) }
      cache = folder
      entries = selected.to_h { |name| [File.join(views, name.to_s), template(texts[name])] }
      SharedKernel::Protocol::Cache.write(cache, {}, entries)
      [views, cache]
    end

    def template(text)
      SharedKernel::Protocol::Cache::TemplateText.new(text:, instrumented: text.b.sub(TEXT.chomp, INSTRUMENTED.chomp))
    end

    def installed(views, cache)
      <<~RUBY
        require "pym/project_process/runtime"
        module PokaYokeMutation
          ProjectProcess::Runtime::Loader.install(#{cache.inspect})
          ProjectProcess::Runtime::Loader.hook(#{cache.inspect})
          ProjectProcess::Runtime::Loader.watch
        end
        VIEWS = #{views.inspect}
      RUBY
    end

    # Renders with no red rabbit active, and then with red rabbit 1 active, and prints
    # both as one line of JSON.
    def both(render)
      <<~RUBY
        require "json"
        module PokaYokeMutation
          first = (#{render})
          ProjectProcess::Runtime.activate_red_rabbit(1)
          puts JSON.generate([first, (#{render})])
        end
      RUBY
    end
  end
end
