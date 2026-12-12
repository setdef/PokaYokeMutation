# frozen_string_literal: true

require_relative("gate_impact")

namespace :gate do
  desc "Run what a change since GREEN, a commit whose tree passed the gate, can reach: the whole gate, or, for " \
    "Markdown outside test/ and for images under docs/images/, only RuboCop, the REUSE tool, and the link check, " \
    "which read those files. Pass narrow as the second argument to refuse, before any check runs, a change that " \
    "needs the whole gate"
  task :impact, %i[green narrow] do |_task, arguments|
    green = arguments[:green].to_s
    abort(%(Name a commit whose tree passed the gate: rake "gate:impact[COMMIT]")) if green.empty?

    run = lambda do |command|
      output = IO.popen(command, &:read)
      abort("#{command.join(' ')} failed.") unless Process.last_status&.success?
      output
    end
    impact = GateImpact.since(green, run)
    refusal = impact.refusal(arguments[:narrow].to_s)
    abort(refusal) if refusal
    puts(impact)
    next Rake::Task["default"].invoke if impact.whole?

    impact.checks.each { |check| Rake::Task[check].invoke }
    files = impact.linted(run)
    sh("bundle", "exec", "rubocop", "--force-exclusion", "--", *files) unless files.empty?
  end
end
