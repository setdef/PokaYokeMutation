# frozen_string_literal: true

require "fileutils"
require "securerandom"

module PokaYokeMutation
  module Orchestrator
    module ProjectOutput
      class OutputFile
        module WholeFile
          NEW = File::WRONLY | File::CREAT | File::EXCL | File::BINARY
          private_constant(:NEW)

          def self.write(path, content)
            beside(path, content) { |fresh| File.rename(fresh, path) }
          end

          def self.check(path)
            beside(path, "") { |_fresh| nil }
          end

          def self.beside(path, content)
            fresh = "#{path}.#{SecureRandom.hex(8)}.tmp"
            begin
              File.open(fresh, NEW) { |file| file.write(content) }
              yield(fresh)
            ensure
              # A signal waits until the new file is gone, so that none stays
              # beside the old one when the rename never came.
              Thread.handle_interrupt(Object => :never) { FileUtils.rm_f(fresh) }
            end
          end
          private_class_method(:beside)
        end
      end
    end
  end
end
