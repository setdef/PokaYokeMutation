# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/shared_kernel/protocol/cache"
require "pym/shared_kernel/protocol/cache/template_text"
require "tmpdir"

module PokaYokeMutation
  # Checks how the orchestrator writes each template's text and instrumented
  # template to the cache, and how a project process reads them.
  class CacheTemplatesTest < Minitest::Test
    parallelize_me!

    def directory
      @directory ||= Dir.mktmpdir
    end

    def teardown
      FileUtils.remove_entry(@directory) if @directory
    end

    def written(**sources)
      SharedKernel::Protocol::Cache.write(directory, sources.transform_keys(&:to_s))
    end

    def template(text, instrumented)
      SharedKernel::Protocol::Cache::TemplateText.new(text:, instrumented:)
    end

    def templates(**texts)
      SharedKernel::Protocol::Cache.write(directory, {}, texts.to_h { |path, pair| [path.to_s, template(*pair)] })
      SharedKernel::Protocol::Cache.templates(directory, nil)
    end

    def test_a_template_reads_back_its_instrumented_template_and_its_text
      file = templates("/app/views/show.html.erb": ["<%= 1 %>\n", "<%= 2 %>\n"]).file("/app/views/show.html.erb")
      texts = [SharedKernel::Protocol::Cache.text(file), SharedKernel::Protocol::Cache.original(file)]

      assert_equal(["<%= 2 %>\n", "<%= 1 %>\n".b], texts)
    end

    def test_the_text_of_a_template_keeps_its_bytes_and_reads_as_binary
      text = "\xEF\xBB\xBF<p>Café</p>\r\n"
      file = templates("/app/views/show.html.erb": [text, text]).file("/app/views/show.html.erb")
      original = SharedKernel::Protocol::Cache.original(file)

      assert_equal([text.b, Encoding::BINARY], [original, original.encoding])
    end

    def test_templates_and_ruby_files_are_apart
      sources = { "/app/lib/invoice.rb": "1\n" }.transform_keys(&:to_s)
      templates = { "/app/views/show.html.erb": template("a\n", "b\n") }.transform_keys(&:to_s)
      SharedKernel::Protocol::Cache.write(directory, sources, templates)
      tables = [
        SharedKernel::Protocol::Cache.read(directory, nil),
        SharedKernel::Protocol::Cache.templates(directory, nil),
      ]

      assert_equal([["/app/lib/invoice.rb"], ["/app/views/show.html.erb"]], tables.map(&:paths))
    end

    def test_a_cache_of_ruby_files_alone_has_no_template
      written("/app/lib/invoice.rb": "1\n")

      assert_empty(SharedKernel::Protocol::Cache.templates(directory, nil).paths)
    end

    def test_a_template_path_that_holds_a_nul_byte_is_refused_and_nothing_is_written
      templates = { "/app/views/sh\0ow.erb": template("a\n", "b\n") }.transform_keys(&:to_s)

      assert_raises(ArgumentError) { SharedKernel::Protocol::Cache.write(directory, {}, templates) }
      assert_empty(Dir.children(directory))
    end
  end
end
