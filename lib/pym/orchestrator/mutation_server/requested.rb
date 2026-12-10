# frozen_string_literal: true

require_relative "../scope"
require_relative "discovered_file"
require_relative "fault"
require_relative "file_range"
require_relative "named_red_rabbit"
require_relative "places"

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      class Requested
        FILES = 'The "files" of a request are a list.'
        private_constant(:FILES)

        def initialize(params, root)
          @params = params
          @root = root
          @places = Places.new(root)
        end

        def target
          red_rabbits = @params[:mutants]
          return named(red_rabbits) if red_rabbits

          files = @params[:files]
          files ? areas(files) : Scope::EVERY
        end

        private def areas(files)
          raise(Fault.invalid_params(FILES)) unless files.is_a?(Array)

          Scope::Areas.new(@root, files.map { |file| FileRange.new(file).area(@places) })
        end

        private def named(red_rabbits)
          NamedRedRabbit.refuse unless red_rabbits.is_a?(Hash)

          parts = red_rabbits.flat_map { |path, file| DiscoveredFile.new(file).parts(@places.of(path.to_s)) }
          Scope::Areas.new(@root, parts)
        end
      end
    end
  end
end
