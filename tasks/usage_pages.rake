# frozen_string_literal: true

require_relative("usage_pages")

namespace :docs do
  desc "Write the reference pages of the pym command and of its configuration file from pym.usage.kdl"
  task :usage_pages do
    UsagePage::ALL.each { |page| File.binwrite(page.path, page.text) }
  end
end
