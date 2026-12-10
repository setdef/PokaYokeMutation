# frozen_string_literal: true

require_relative "../test_helper"
require "yaml"

# The workflow files and the scripts of the repository, for the tests of the
# workflows. A workflow loads with YAML.safe_load_file, as CONTRIBUTING.md
# says every YAML file does, with the aliases that GitHub's syntax allows.
# Psych reads the key +on+ as true.
module WorkflowFiles
  ROOT = File.expand_path("../..", __dir__)
  private_constant(:ROOT)

  private def workflow(name)
    YAML.safe_load_file(workflow_path(name), aliases: true, permitted_classes: [])
  end

  private def workflow_path(name)
    File.join(ROOT, ".github", "workflows", name)
  end

  private def script_text(name)
    File.read(File.join(ROOT, ".github", "scripts", name))
  end
end
