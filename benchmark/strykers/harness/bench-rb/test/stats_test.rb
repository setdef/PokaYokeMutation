# frozen_string_literal: true

require "test_helper"

describe "sum" do
  it "adds numbers" do
    assert_equal 6.5, Logsum.sum([1, 2, 3.5])
    assert_equal 0, Logsum.sum([])
  end
end

describe "mean" do
  it "averages numbers" do
    assert_equal 3, Logsum.mean([1, 2, 6])
  end

  it "returns 0 for no numbers" do
    assert_equal 0, Logsum.mean([])
  end
end

describe "sorted_copy" do
  it "sorts numerically without changing the original" do
    values = [10, 9, 100, 1]
    assert_equal [1, 9, 10, 100], Logsum.sorted_copy(values)
    assert_equal [10, 9, 100, 1], values
  end
end

describe "percentile" do
  let(:sorted) { [1, 2, 3, 4, 5, 6, 7, 8, 9, 10] }

  it "uses the nearest rank" do
    assert_equal 5, Logsum.percentile(sorted, 50)
    assert_equal 9, Logsum.percentile(sorted, 90)
    assert_equal 10, Logsum.percentile(sorted, 99)
    assert_equal 10, Logsum.percentile(sorted, 100)
    assert_equal 1, Logsum.percentile(sorted, 10)
    assert_equal 2, Logsum.percentile(sorted, 11)
  end

  it "returns the first value for 0" do
    assert_equal 1, Logsum.percentile(sorted, 0)
  end

  it "returns 0 for no values" do
    assert_equal 0, Logsum.percentile([], 50)
  end
end

describe "latency_of" do
  it "describes a set of times" do
    assert_equal(
      Latency.new(count: 4, min: 0.1, mean: 0.25, p50: 0.2, p90: 0.4, p99: 0.4, max: 0.4),
      Logsum.latency_of([0.4, 0.1, 0.2, 0.3])
    )
  end

  it "describes no times as zeros" do
    assert_equal(
      Latency.new(count: 0, min: 0, mean: 0, p50: 0, p90: 0, p99: 0, max: 0),
      Logsum.latency_of([])
    )
  end
end
