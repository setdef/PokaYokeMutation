# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    class ChildStart < Data.define(:work, :writer, :errors, :group)
      # @dynamic work, writer, errors, group
    end
  end
end
