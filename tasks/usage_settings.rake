# frozen_string_literal: true

require_relative("usage_settings")

namespace :usage do
  desc "Write the options of the configuration file into #{UsageSettings::PATH}, from the code and from " \
    "tasks/usage_settings.yml"
  task :settings do
    File.binwrite(UsageSettings::PATH, UsageSettings.of_pym.spec(File.read(UsageSettings::PATH)))
  end
end
