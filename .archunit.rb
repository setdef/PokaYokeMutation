# frozen_string_literal: true

# The lines that lib/'s layout draws between the programs that load its files,
# the shared kernel that more than one program loads, and the two sides of the
# orchestrator. `rake architecture` has ArchUnitRuby check every
# require_relative of lib/ against these rules, with lib/ as the project, so
# each path here starts below lib/.
#
# Each set of allowed files is one anchored pattern: in ArchUnitRuby 1.2.0, a
# file depends on targets chained with a second in_path only when it matches
# every one of them.

kernel = %r{\Apym/(?:shared_kernel/.+|namespace\.rb)\z}

rule "The shared kernel requires only its own files and namespace.rb" do
  project_files.in_path("pym/shared_kernel/**").should.depend_on_files.in_path(kernel)
end

rule "The shared kernel's generic code requires only its own files and namespace.rb" do
  project_files.in_path("pym/shared_kernel/generic/**")
    .should.depend_on_files.in_path(%r{\Apym/(?:shared_kernel/generic/.+|namespace\.rb)\z})
end

programs = %w[launcher live_log_server parse_worker project_process].to_h do |program|
  [program, %r{\Apym/#{program}(?:\.rb|/.+)\z}]
end
programs["orchestrator"] = %r{\Apym(?:\.rb|/orchestrator/.+)\z}
programs.each do |program, files|
  rule "The #{program} requires only its own files, the shared kernel, namespace.rb, and version.rb" do
    project_files.in_path(files).should.depend_on_files.in_path(Regexp.union(files, kernel, %r{\Apym/version\.rb\z}))
  end
end

language_constructs = "pym/orchestrator/language_constructs/**"

rule "The orchestrator's verification requires nothing of its language constructs" do
  project_files.in_path("pym/orchestrator/verification/**").should_not.depend_on_files.in_path(language_constructs)
end

rule "Only the instrumentation and the check of construct names require the language constructs" do
  allowed = %w[
    pym/orchestrator/instrumentation.rb
    pym/orchestrator/instrumentation/**
    pym/orchestrator/configure/checks/unknown_language_construct_names.rb
  ]
  project_files.in_path("**", except: { in_path: [language_constructs, *allowed] })
    .should_not.depend_on_files.in_path(language_constructs)
end
