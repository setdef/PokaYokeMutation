# frozen_string_literal: true

require_relative("config_schema")

namespace :config do
  desc "Write #{ConfigSchema::PATH}, the KDL Schema of the configuration file, from the options that pym takes"
  task :schema do
    File.binwrite(ConfigSchema::PATH, ConfigSchema.of_pym.to_s)
  end
end
