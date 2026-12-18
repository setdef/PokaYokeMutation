# frozen_string_literal: true

module Logsum
  Timestamp = Data.define(:year, :month, :day, :hour, :minute, :second)

  LogEntry = Data.define(
    :line_number, :host, :user, :timestamp, :method, :path, :protocol,
    :status, :bytes, :referer, :agent, :seconds
  )

  LineError = Data.define(:line_number, :message)

  Filters = Data.define(
    :methods, :statuses, :hosts, :path_prefix, :min_seconds, :no_bots, :since, :until
  )

  Options = Struct.new(
    :file, :sections, :top, :help, :format, :bucket, :methods, :statuses, :hosts,
    :path_prefix, :min_seconds, :normalize, :no_bots, :depth, :min_count, :since, :until,
    keyword_init: true
  )

  Count = Data.define(:key, :count)

  Rate = Struct.new(:key, :total, :failures, keyword_init: true)

  Timing = Data.define(:key, :requests, :mean, :max)

  Session = Struct.new(:host, :requests, :first, :start, :end, keyword_init: true)

  Latency = Data.define(:count, :min, :mean, :p50, :p90, :p99, :max)

  Summary = Data.define(
    :total, :bytes, :statuses, :classes, :methods, :paths, :hosts, :agents, :systems,
    :buckets, :kinds, :weekdays, :referers, :bandwidth, :peaks, :rates, :sessions,
    :timings, :latency, :slowest, :largest, :errors
  )

  Table = Data.define(:name, :title, :headers, :rows)
end
