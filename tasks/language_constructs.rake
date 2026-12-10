# frozen_string_literal: true

namespace :docs do
  desc "Write docs/reference/language-constructs.md, the reference page of the language constructs, from " \
    "tasks/language_constructs.yml and the error simulator"
  task :language_constructs do
    # Only when the task runs: the error simulator loads the copy of
    # regexp_parser that the gem carries, and RuboCop, in the same Rake
    # process, loads the bundle's.
    require_relative("language_constructs")
    File.binwrite(LanguageConstructs::PATH, LanguageConstructs.of_pym.to_s)
  end
end
