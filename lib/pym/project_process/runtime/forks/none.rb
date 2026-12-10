# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module Forks
        module None
          def self.path
            File::NULL
          end

          def self.drain(_buckets)
            nil
          end

          def self.recorded(_ids, _bucket)
            nil
          end

          def self.load_began(_path)
            nil
          end
        end
      end
    end
  end
end
