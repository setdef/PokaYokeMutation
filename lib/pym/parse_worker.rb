# frozen_string_literal: true

# First, so that the const_added hook in namespace.rb catches every constant defined after it.
require_relative "namespace"

require_relative "parse_worker/request_reader"
require_relative "shared_kernel/language_constructs/patches"
require_relative "shared_kernel/language_constructs/syntax"
require_relative "shared_kernel/protocol/parse_reply"

module PokaYokeMutation
  class ParseWorker
    def self.serve(syntax, input = $stdin, output = $stdout)
      output.sync = true
      new(SharedKernel::LanguageConstructs::Syntax.read(syntax), output).answer(input)
    end

    def initialize(syntax, output)
      @syntax = syntax
      @output = output
    end

    def answer(input)
      input.each_line.reduce(+"") do |source, line|
        hear(RequestReader.read(line), source)
      end
    end

    private def hear(message, source)
      return message if message.is_a?(String)

      message.each { |patches| @output.write(verdict(source, patches)) }
      @output.puts
      source
    end

    private def verdict(source, patches)
      text = SharedKernel::LanguageConstructs::Patches.apply(source, patches)
      SharedKernel::Protocol::ParseReply.verdict(@syntax.parse(text).success?)
    end
  end
end
