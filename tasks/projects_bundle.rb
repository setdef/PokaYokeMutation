# frozen_string_literal: true

# How `rake bundle:projects` installs the suite's bundle for the Ruby that the
# tests' projects run on, at the path in PYM_PROJECT_RUBY.
#
# When that Ruby lacks the Bundler that Gemfile.lock was generated with, its
# Bundler installs that one and starts its `bundle` program again. RubyGems
# writes that program with `#!/usr/bin/env ruby`, which runs the first Ruby on
# PATH, and mise puts the suite's Ruby first there. The install runs with the
# projects' Ruby's folder first on PATH, so that the restart runs that Ruby,
# whichever Bundler each Ruby has.
module ProjectsBundle
  # The command that installs the bundle with +ruby+, the path of a Ruby.
  def self.command(ruby)
    [ruby, File.join(File.dirname(ruby), "bundle"), "install", "--quiet"]
  end

  # The PATH of +environment+, a Hash of its variables, with the folder of
  # +ruby+ before the folders it already lists, as a Hash of that one
  # variable to add to +environment+. The name keeps the spelling it has in
  # +environment+, since Windows takes Path and PATH for one variable.
  def self.path(ruby, environment)
    name = environment.keys.find { |key| key.casecmp?("PATH") } || "PATH"
    { name => [File.dirname(ruby), environment[name]].compact.join(File::PATH_SEPARATOR) }
  end
end
