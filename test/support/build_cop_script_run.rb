# frozen_string_literal: true

require_relative "build_cop_script_stand_ins"
require_relative "child_run"
require_relative "locked_gems"
require_relative "scratch_clone"

# How the tests of .github/scripts/build-cop.sh run it: as a subprocess in the
# clone, with the task replaced by one that says what it is told to, gh
# replaced by one that writes down what it was asked and what it was given in
# its environment and in the file it reads its login from, and a push that only
# the App's token reaches the origin with. The script is given its two tokens
# on standard input, as the workflow gives them. Nothing reaches the network.
module BuildCopScriptRun
  include ScratchClone
  include BuildCopScriptStandIns

  SCRIPT = File.expand_path("../../.github/scripts/build-cop.sh", __dir__)
  private_constant(:SCRIPT)

  # What a run on GitHub has, which the script falls back on when the
  # environment names none.
  GITHUB = "https://github.com"
  REPOSITORY = "setdef/PokaYokeMutation"
  RUN_TOKEN = "run-token"
  # What the script reads from the environment, and the tests set one only
  # when they mean to: the variables of whoever runs the tests, which on
  # GitHub's runners include GITHUB_OUTPUT and GITHUB_STEP_SUMMARY, never reach
  # it.
  UNSET = %i[
    GITHUB_OUTPUT GITHUB_STEP_SUMMARY BUILD_COP_DRY_RUN BUILD_COP_REVERT BUILD_COP_LIST_TRIES BUILD_COP_LIST_PAUSE
  ].product([nil]).to_h.freeze
  private_constant(:GITHUB, :REPOSITORY, :RUN_TOKEN, :UNSET)

  private def run_task(source, env)
    File.write(File.join(@work, "tasks", "build_cop.rb"), source)
    ChildRun.capture2e(
      script_environment(env), "bash", SCRIPT, chdir: @work, stdin_data: tokens_given(env), progress: run_progress
    )
  end

  # The App's token, which is the one that GitHub's push accepts unless +env+
  # names another as +push_token+, after the run's own.
  private def tokens_given(env)
    "#{RUN_TOKEN}\n#{env.fetch(:push_token, TOKEN)}\n"
  end

  # What the process that runs the tests has, which is all the script gets
  # besides what the test gives it.
  private def inherited_environment
    ENV.to_h
  end

  # The script's environment: what the tests' process has, less what makes a
  # Ruby set up the tests' bundle, which the script's Ruby needs no gem of, and
  # which took seconds in each Ruby on a busy Windows machine.
  private def script_environment(env)
    inherited = inherited_environment
    path = [File.join(@dir, "bin"), inherited["PATH"]].join(File::PATH_SEPARATOR)
    given = [GIT_ENV, UNSET, server_and_repository, { PATH: path }, env.except(:push_token)]
    environment = variables(inherited, LockedGems.outside_the_bundle, *given)
    environment.merge(pushes_by_token(environment))
  end

  private def server_and_repository
    { GITHUB_SERVER_URL: "https://github.example", GITHUB_REPOSITORY: REPOSITORY }
  end

  # The run's own credentials may not push a workflow file, so a push to the
  # remote the clone knows as origin goes nowhere, and only a push to the URL
  # that the script builds from +environment+, which the git stand-in lets
  # through when the App's token is the login, reaches the origin.
  private def pushes_by_token(environment)
    server = environment["GITHUB_SERVER_URL"] || GITHUB
    repository = environment["GITHUB_REPOSITORY"] || REPOSITORY
    url = "https://#{server.delete_prefix('https://')}/#{repository}"
    settings = [["url.#{@origin}.insteadOf", url], ["remote.origin.pushurl", File.join(@dir, "nowhere.git")]]
    config = settings.each_with_index.flat_map do |(key, value), index|
      [["GIT_CONFIG_KEY_#{index}", key], ["GIT_CONFIG_VALUE_#{index}", value]]
    end
    variables({ GIT_CONFIG_COUNT: settings.size.to_s }, config.to_h)
  end
end
