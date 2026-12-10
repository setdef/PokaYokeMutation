# frozen_string_literal: true

require "net/http"

namespace :rubocop do
  desc "Replace .rubocop_baseline.yml with Kerrick/ruby_quality's config/rubocop.yml at COMMIT, a full commit ID"
  task :baseline, [:commit] do |_task, arguments|
    commit = arguments[:commit].to_s
    usage = "Name a full commit ID of Kerrick/ruby_quality: rake rubocop:baseline[COMMIT]"
    abort(usage) unless commit.match?(/\A\h{40}\z/)

    uri = URI("https://raw.githubusercontent.com/Kerrick/ruby_quality/#{commit}/config/rubocop.yml")
    warn("Downloading #{uri}")
    response = Net::HTTP.start(uri.host.to_s, uri.port, use_ssl: true, open_timeout: 15, read_timeout: 30) do |http|
      http.get(uri.request_uri)
    end
    abort("GitHub answered #{response.code} for #{uri}") unless response.is_a?(Net::HTTPSuccess)

    File.binwrite(".rubocop_baseline.yml", response.body)
    pin = File.read(".rubocop.yml").sub(/commit \h{40}/, "commit #{commit}")
    File.write(".rubocop.yml", pin)
  end
end
