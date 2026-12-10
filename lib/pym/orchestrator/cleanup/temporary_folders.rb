# frozen_string_literal: true

require "fileutils"
require "tmpdir"
require_relative "limit"

module PokaYokeMutation
  module Orchestrator
    module Cleanup
      class TemporaryFolders
        def initialize(limit = Limit::SYSTEM)
          @limit = limit
          @paths = Set.new
        end

        def make(prefix)
          Dir.mktmpdir(prefix).tap { |path| @paths << path }
        end

        def remove(path)
          deleting(path, false)
        end

        def remove_quietly(path)
          deleting(path, true)
        end

        def forget(path)
          @paths.delete(path)
          nil
        end

        def left
          @paths.select { |path| File.exist?(path) }
        end

        private def deleting(path, force)
          # Past the limit, the folder stays, as it does after a second signal.
          @limit.within { FileUtils.remove_entry(path, force) }
          forget(path) unless File.exist?(path)
          nil
        end
      end
    end
  end
end
