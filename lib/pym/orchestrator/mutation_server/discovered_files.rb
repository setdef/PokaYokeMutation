# frozen_string_literal: true

require_relative "../report_schema/discovered_red_rabbit"
require_relative "../report_schema/project_file"
require_relative "file_key"

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      class DiscoveredFiles
        def initialize(found)
          @found = found
        end

        def to_h
          by_file = @found.every_red_rabbit.group_by(&:file)
          by_file.to_h { |name, red_rabbits| [FileKey.of(name), { mutants: documents(name, red_rabbits) }] }
        end

        private def documents(name, red_rabbits)
          file = ReportSchema::ProjectFile.new(name, @found.texts[name])
          red_rabbits.map { |red_rabbit| ReportSchema::DiscoveredRedRabbit.new(red_rabbit, red_rabbit.location_in(file)).to_h }
        end
      end
    end
  end
end
