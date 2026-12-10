# frozen_string_literal: true

require "uri"
require_relative("base_url")
require_relative("providers")
require_relative("report_path")

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module Dashboard
        class Destination
          def initialize(settings, env)
            @settings = settings
            @provider = Providers.detect(env)
          end

          def url
            project = String(@settings.dashboard_project || @provider.project)
            version = String(@settings.dashboard_version || @provider.version)
            return if project.empty? || version.empty?

            "#{BaseUrl.new(@settings.dashboard_base_url)}#{ReportPath.new(project, version)}#{module_query}"
          end

          private def module_query
            name = String(@settings.dashboard_module)
            "?module=#{URI.encode_uri_component(name)}" unless name.empty?
          end
        end
      end
    end
  end
end
