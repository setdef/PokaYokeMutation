# frozen_string_literal: true

require "test_helper"

describe "format_bytes" do
  it "uses the largest unit below 1024 of the next" do
    assert_equal "0 B", Logsum.format_bytes(0)
    assert_equal "1023 B", Logsum.format_bytes(1023)
    assert_equal "1.0 KiB", Logsum.format_bytes(1024)
    assert_equal "1.5 KiB", Logsum.format_bytes(1536)
    assert_equal "1024.0 KiB", Logsum.format_bytes(1024 * 1024 - 1)
    assert_equal "1.0 MiB", Logsum.format_bytes(1024 * 1024)
    assert_equal "5.0 MiB", Logsum.format_bytes(5 * 1024 * 1024)
    assert_equal "1024.0 MiB", Logsum.format_bytes(1024 * 1024 * 1024 - 1)
    assert_equal "1.0 GiB", Logsum.format_bytes(1024 * 1024 * 1024)
    assert_equal "3.0 GiB", Logsum.format_bytes(3 * 1024 * 1024 * 1024)
  end
end

describe "format_percent" do
  it "gives one decimal" do
    assert_equal "33.3%", Logsum.format_percent(1, 3)
    assert_equal "100.0%", Logsum.format_percent(1, 1)
    assert_equal "0.0%", Logsum.format_percent(0, 5)
  end

  it "gives 0.0% of nothing" do
    assert_equal "0.0%", Logsum.format_percent(0, 0)
  end
end

describe "format_seconds" do
  it "uses milliseconds below one second" do
    assert_equal "0 ms", Logsum.format_seconds(0)
    assert_equal "123 ms", Logsum.format_seconds(0.1234)
    assert_equal "1000 ms", Logsum.format_seconds(0.9996)
  end

  it "uses seconds from one second" do
    assert_equal "1.00 s", Logsum.format_seconds(1)
    assert_equal "12.50 s", Logsum.format_seconds(12.5)
    assert_equal "2.50 s", Logsum.format_seconds(2.5)
  end
end

describe "format_duration" do
  it "shows seconds, minutes, or hours as needed" do
    assert_equal "0s", Logsum.format_duration(0)
    assert_equal "59s", Logsum.format_duration(59)
    assert_equal "1m 00s", Logsum.format_duration(60)
    assert_equal "2m 05s", Logsum.format_duration(125)
    assert_equal "59m 59s", Logsum.format_duration(3599)
    assert_equal "1h 00m 00s", Logsum.format_duration(3600)
    assert_equal "1h 01m 01s", Logsum.format_duration(3661)
    assert_equal "10h 59m 59s", Logsum.format_duration(36000 + 59 * 60 + 59)
  end
end

describe "bar" do
  it "scales a count to a width" do
    assert_equal "#" * 10, Logsum.bar(5, 10, 20)
    assert_equal "#" * 20, Logsum.bar(10, 10, 20)
    assert_equal "", Logsum.bar(0, 10, 20)
    assert_equal "#######", Logsum.bar(1, 3, 20)
  end

  it "is empty when the most is 0" do
    assert_equal "", Logsum.bar(0, 0, 20)
  end
end

describe "padding" do
  it "pads on the left and on the right" do
    assert_equal "  ab", Logsum.pad_left("ab", 4)
    assert_equal "ab  ", Logsum.pad_right("ab", 4)
    assert_equal "abcd", Logsum.pad_left("abcd", 2)
  end
end

describe "csv_field" do
  it "quotes a field only when it needs it" do
    assert_equal "plain", Logsum.csv_field("plain")
    assert_equal '"a,b"', Logsum.csv_field("a,b")
    assert_equal '"say ""hi"""', Logsum.csv_field('say "hi"')
    assert_equal "\"a\nb\"", Logsum.csv_field("a\nb")
    assert_equal "", Logsum.csv_field("")
  end
end

describe "markdown_cell" do
  it "escapes the pipe" do
    assert_equal "a\\|b\\|c", Logsum.markdown_cell("a|b|c")
    assert_equal "plain", Logsum.markdown_cell("plain")
  end
end
