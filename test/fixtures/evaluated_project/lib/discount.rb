# frozen_string_literal: true

define_singleton_method(:rate) { |total| (total >= 100) ? 10 : 0 }
