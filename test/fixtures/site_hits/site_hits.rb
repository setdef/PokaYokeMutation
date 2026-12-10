# frozen_string_literal: true

require "pym/project_process/runtime"

module PokaYokeMutation
  # Writes the hits that the runtime recorded to the file that PYM_HITS
  # names, when the program ends, for a test to read.
  path = ENV.fetch("PYM_HITS", nil)
  if path
    at_exit do
      ProjectProcess::Runtime::RECORDER.drain
      File.write(path, ProjectProcess::Runtime::RECORDER.static.sort.join(" "))
    end
  end
end
