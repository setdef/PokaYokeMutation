# frozen_string_literal: true

require_relative "types"

module Logsum
  module_function

  def sum(values)
    values.reduce(0) { |total, value| total + value }
  end

  def mean(values)
    return 0 if values.empty?

    sum(values).fdiv(values.length)
  end

  def sorted_copy(values)
    values.sort
  end

  def stable_sort(values, compare)
    values.each_with_index
      .sort { |(a, i), (b, j)| compare.call(a, b).nonzero? || (i <=> j) }
      .map(&:first)
  end

  def percentile(sorted, percent)
    return 0 if sorted.empty?

    rank = ((percent / 100.0) * sorted.length).ceil
    index = [rank, 1].max - 1
    sorted[index]
  end

  def latency_of(values)
    sorted = sorted_copy(values)
    Latency.new(
      count: sorted.length,
      min: percentile(sorted, 0),
      mean: mean(sorted),
      p50: percentile(sorted, 50),
      p90: percentile(sorted, 90),
      p99: percentile(sorted, 99),
      max: percentile(sorted, 100)
    )
  end
end
