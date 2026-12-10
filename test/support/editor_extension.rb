# frozen_string_literal: true

require_relative("served_client")

# Stryker Mutator's VS Code extension as it talks to `pym serve stdio`
# (stryker-mutator/editor-plugins, packages/vscode-plugin, 0.5.2): the
# requests it sends, in its order, and what it shows of the answers. It
# configures the server with no configuration file, asks for every red
# rabbit, and its command "Run Mutation Tests for File" asks for one file's
# red rabbits by the path from the workspace's folder. It marks a red rabbit
# with Killed, Timeout, CompileError, or RuntimeError as passed and any other
# but Ignored as failed, labels it in the Testing view with its language
# construct and where it starts, and gives a failed one the message of its
# language construct and status.
class EditorExtension
  PASSED = %w[Killed Timeout CompileError RuntimeError].freeze
  private_constant(:PASSED)

  def initialize(client)
    @client = client
  end

  # The answer to the request that the extension sends first.
  def configure
    answer("configure")[:result]
  end

  # Every red rabbit, by file, as the extension asks for them once it has
  # configured the server.
  def discover
    answer("discover").dig(:result, :files)
  end

  # The result of each red rabbit of +path+, from the notifications that come
  # before the answer to the command for one file. An answer with anything
  # but no files raises, as a request that the server refuses does.
  def run_file(path)
    *notes, done = @client.until_answer(@client.request("mutationTest", files: [{ path: }]))
    raise(ArgumentError, "The server answered #{done.inspect}.") unless done[:result] == { files: {} }

    notes.flat_map { |note| note.dig(:params, :files, path.to_sym, :mutants) }
  end

  def passed?(result)
    PASSED.include?(result[:status])
  end

  # The red rabbit's name in the Testing view.
  def label(result)
    start = result.dig(:location, :start)
    "#{result[:mutatorName]} (Ln #{start[:line]}, Col #{start[:column]})"
  end

  # The message of a failed red rabbit.
  def message(result)
    "#{result[:mutatorName]} #{result[:status]}"
  end

  private def answer(method)
    @client.until_answer(@client.request(method)).last
  end
end
