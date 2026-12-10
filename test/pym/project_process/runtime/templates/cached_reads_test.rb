# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/project_process/runtime/templates/cached"
require "pym/shared_kernel/protocol/cache"
require "pym/shared_kernel/protocol/cache/template_text"
require "tmpdir"

module PokaYokeMutation
  # Checks how a project process finds a template's instrumented text from a
  # text that a library read in each way that changes a file's bytes, and which
  # template's text a text is when it is the bytes of one and the read of
  # another.
  class TemplatesCachedReadsTest < Minitest::Test
    parallelize_me!

    SHOW = "/app/views/show.html.erb"
    EDIT = "/app/views/edit.html.erb"
    SWITCHED = "<p><%= (::PokaYokeMutation::Active.id == 1 ? (a - b) : " \
      "(::PokaYokeMutation::Active.hit(1); (a + b))) %></p>"
    private_constant(:EDIT, :SHOW, :SWITCHED)

    def teardown
      FileUtils.remove_entry(@directory) if @directory
    end

    def templates(**texts)
      @directory = Dir.mktmpdir
      pairs = texts.to_h { |path, (text, instrumented)| [path.to_s, SharedKernel::Protocol::Cache::TemplateText.new(text:, instrumented:)] }
      SharedKernel::Protocol::Cache.write(@directory, {}, pairs)
      ProjectProcess::Runtime::Templates::Cached.new(SharedKernel::Protocol::Cache.templates(@directory, nil))
    end

    def show(text = "<p><%= a + b %></p>\n", instrumented = "#{SWITCHED}\n")
      templates(SHOW.to_sym => [text, instrumented])
    end

    def test_the_instrumented_text_comes_in_the_encoding_of_the_text_given
      served = show.text("<p><%= a + b %></p>\n".b, nil, "ERB.new")

      assert_equal(["#{SWITCHED}\n".b, Encoding::BINARY], [served, served.encoding])
    end

    def test_text_read_with_its_crlf_turned_into_lf_gets_its_instrumented_text_with_lf
      served = show("<p>\r\n<%= a + b %></p>\r\n", "<p>\r\n#{SWITCHED.delete_prefix('<p>')}\r\n")

      assert_equal("<p>\n#{SWITCHED.delete_prefix('<p>')}\n", served.text("<p>\n<%= a + b %></p>\n", nil, "ERB.new"))
    end

    def test_text_read_without_its_byte_order_mark_gets_its_instrumented_text_without_one
      bom = "\xEF\xBB\xBF"
      served = show("#{bom}<p><%= a + b %></p>\n", "#{bom}#{SWITCHED}\n")

      assert_equal("#{SWITCHED}\n", served.text("<p><%= a + b %></p>\n", nil, "ERB.new"))
    end

    # A read can leave out the byte order mark, turn each CRLF into a LF, or do
    # both, and each gets the instrumented text read the same way.
    def test_text_read_in_each_of_the_four_ways_gets_its_instrumented_text_read_the_same_way
      bom = "\xEF\xBB\xBF"
      switch = SWITCHED.delete_prefix("<p>")
      served = show("#{bom}<p>\r\n<%= a + b %></p>\r\n", "#{bom}<p>\r\n#{switch}\r\n")
      reads = ["#{bom}<p>\r\n<%= a + b %></p>\r\n", "<p>\r\n<%= a + b %></p>\r\n"]
      reads += ["#{bom}<p>\n<%= a + b %></p>\n", "<p>\n<%= a + b %></p>\n"]
      expected = ["#{bom}<p>\r\n#{switch}\r\n", "<p>\r\n#{switch}\r\n"]
      expected += ["#{bom}<p>\n#{switch}\n", "<p>\n#{switch}\n"]

      assert_equal(expected, reads.map { |text| served.text(text, nil, "ERB.new") })
    end

    def test_the_instrumented_text_of_a_text_in_utf8_comes_in_utf8
      instrumented = "<p>caf\u00E9 #{SWITCHED.delete_prefix('<p>')}\n"
      text = "<p>caf\u00E9 <%= a + b %></p>\n"
      served = show(text, instrumented).text(text.dup, nil, "ERB.new")

      assert_equal([instrumented, Encoding::UTF_8], [served, served.encoding])
    end

    # One template's bytes are that template's, whatever another's text reads as
    # once its byte order mark is gone.
    def test_a_templates_own_bytes_come_before_another_templates_text_without_its_byte_order_mark
      bom = "\xEF\xBB\xBF"
      texts = templates(SHOW.to_sym => ["#{bom}<%= 1 %>\n", "<%= 2 %>\n"], EDIT.to_sym => ["<%= 1 %>\n", "<%= 3 %>\n"])

      assert_equal("<%= 3 %>\n", texts.text("<%= 1 %>\n", nil, "ERB.new"))
    end

    # One template's bytes are that template's, whatever another's text reads as
    # once its carriage returns are gone.
    def test_a_templates_own_bytes_come_before_another_templates_text_without_its_crs
      texts = templates(SHOW.to_sym => ["<%= 1 %>\r\n", "<%= 2 %>\r\n"], EDIT.to_sym => ["<%= 1 %>\n", "<%= 3 %>\n"])

      assert_equal("<%= 3 %>\n", texts.text("<%= 1 %>\n", nil, "ERB.new"))
    end
  end
end
