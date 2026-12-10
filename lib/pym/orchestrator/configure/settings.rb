# frozen_string_literal: true

require_relative("config")
require_relative("default_origin")
require_relative("origin")
require_relative("setting")
require_relative("sources")

module PokaYokeMutation
  module Orchestrator
    class Configure
      module Settings
        def self.from_file(entries, origin)
          entries.map { |entry| from_entry(entry, origin) }
        end

        def self.from_entry(entry, origin)
          keys = entry.keys
          Setting.new(keys.join("."), entry.value, origin, keys)
        end

        def self.from_project(root, file)
          located = Sources.locate(root, file)
          return [] unless located

          source = located.source
          from_file(source.read || [], source.origin)
        end

        def self.from_flags(options)
          options.map { |name, value| Setting.new(name.to_s, value, Origin.flags) }
        end

        def self.merge(settings)
          settings.to_h { |setting| [setting.name, setting] }
        end

        def self.repeated(settings)
          groups = settings.group_by { |setting| [setting.name, setting.origin] }
          groups.values.select { |group| group.size > 1 }
        end

        def self.effective(merged, name)
          merged[name] || Setting.new(name, Config::DEFAULTS[Config::OPTIONS[name]], DefaultOrigin.instance)
        end
        private_class_method(:from_entry)
      end
    end
  end
end
