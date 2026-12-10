# frozen_string_literal: true

require_relative("../test_helper")
require_relative("config_files")
require "pym/orchestrator/configure/sources/kdl_file"

module PokaYokeMutation
  # Reads KDL text with the adapter for KDL files, and writes options as KDL
  # text, for the tests of the adapter.
  module ::KdlFiles
    include ConfigFiles

    # The entries of a file that holds the text.
    def read_kdl(text)
      in_file(text) { |path| Orchestrator::Configure::Sources::KdlFile.new(path).read }
    end

    # The message of the error for a file called config.kdl that holds the
    # text.
    def kdl_refusal(text)
      in_file(text) do |path|
        error = assert_raises(Orchestrator::Configure::Error) { Orchestrator::Configure::Sources::KdlFile.new(path, label: "config.kdl").read }
        error.message
      end
    end

    # The options that the text holds, as the entries read them: a Hash from
    # each option's name, as Orchestrator::Configure::Config::OPTIONS spells
    # it, to its value.
    def options_of(text)
      read_kdl(text).to_h { |read| [read.keys.join(".").to_sym, read.value] }
    end

    def entry(keys, value)
      Orchestrator::Configure::Sources::Entry.new(keys, value)
    end

    # The text of a KDL file that holds the options, nested Hashes keyed by
    # the options' names, as strings or symbols, as
    # Orchestrator::Configure::Config::OPTIONS spells them.
    def kdl_text(options)
      spelling = Orchestrator::Configure::Origin.kdl("")
      nodes = options.map { |name, value| kdl_node(spelling.spell(name.to_s), value) }
      nodes.join
    end

    # An option's name as the KDL file spells it.
    def kdl_name(name)
      Orchestrator::Configure::Origin.kdl("").spell(name.to_s)
    end

    # The arguments of a node that holds the value, a list as its items, as
    # the file writes them and as a message shows them.
    def kdl_values(value)
      values = value.nil? ? [nil] : Array(value)
      values.map { |item| kdl_value(item) }
        .join(" ")
    end

    private def kdl_node(name, value)
      return "#{name} {\n#{kdl_text(value)}}\n" if value.is_a?(Hash)

      "#{name} #{kdl_values(value)}\n"
    end

    private def kdl_value(value)
      case value
      when true, false, nil then "##{value.inspect.sub('nil', 'null')}"
      when String then value.inspect
      else value.to_s
      end
    end
  end
end
