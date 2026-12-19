# frozen_string_literal: true

require "open3"

# What the pre-push hook (.githooks/pre-push) does with a push: installs what
# the gate needs, then runs `rake "gate:impact[GREEN]"` once for each commit
# that the push replaces, and refuses the push when any step fails. Git gives
# the hook one line for each ref pushed, on standard input: the local ref, the
# local commit, the remote ref, and the commit that the remote ref has now,
# which is all zeros for a ref that the remote lacks.
#
# GREEN is the commit that the remote ref has now, which the gate passed when
# it was pushed. A new branch has none, so its GREEN is the remote's trunk, as
# this clone last fetched it. A push of only deletions and tags runs nothing.
#
# The gate reads the files of the folder it runs in, so the hook refuses a push
# whose commit isn't the one checked out, or whose folder holds a change that
# no commit does: the gate would then say nothing of the commit pushed.
#
# The logic is Ruby, and the hook a line that starts it, so that a test
# (test/tasks/pre_push_test.rb) reaches it on every system.
class PrePush
  # One ref of a push, as git's line for it says.
  class Ref < Data.define(:local_ref, :local_oid, :remote_ref, :remote_oid)
    # @dynamic local_ref, local_oid, remote_ref, remote_oid

    # The ref that git's +line+ says.
    def self.parse(line)
      local_ref, local_oid, remote_ref, remote_oid = line.split
      new(local_ref.to_s, local_oid.to_s, remote_ref.to_s, remote_oid.to_s)
    end

    # Whether the push deletes the remote ref.
    def deletion? = zeros?(local_oid)

    # Whether the push sends a tag, whose commit the push of a branch checked.
    def tag? = remote_ref.start_with?("refs/tags/")

    # Whether the remote lacks the ref.
    def new? = zeros?(remote_oid)

    private def zeros?(oid) = oid.match?(/\A0+\z/)
  end

  # A command of the hook, with the variables that it adds to the environment.
  class Step < Data.define(:command, :environment)
    # @dynamic command, environment
  end

  # Starts the commands of the hook in +root+, each with an empty standard
  # input, since the hook reads git's lines from its own.
  class Shell
    # Git sets variables for a hook that point to the repository that it runs
    # the hook for. A command that starts git in another repository, as the
    # gate's tests do, would work in this one, so each of git's variables for
    # a repository is unset, as the value nil does in a spawn.
    def self.outside_repository(root)
      names, = Open3.capture2("git", "rev-parse", "--local-env-vars")
      new(root, names.split.to_h { |name| [name, nil] })
    end

    def initialize(root, environment)
      @root = root
      @environment = environment
    end

    # What +command+ printed, without its final newline, or nil when it failed.
    def capture(*command)
      out, status = Open3.capture2(@environment, *command, chdir: @root, err: File::NULL)
      out.chomp if status.success?
    end

    # Whether +step+, which prints as it runs, succeeded.
    def succeeds?(step)
      # Process.spawn takes string keys, which RuboCop's Style/StringHashKeys forbids in a literal.
      environment = @environment.merge(step.environment.transform_keys(&:to_s))
      system(environment, *step.command, chdir: @root, in: File::NULL) == true
    end
  end

  # Raised for a push that the gate can't vouch for.
  class Refusal < StandardError; end

  # The branch of the remote that a new branch is compared with.
  TRUNK = "trunk"

  # The gate's task, which takes the commit to compare with.
  GATE = "gate:impact"
  public_constant(:Ref, :Step, :Shell, :Refusal)
  private_constant(:TRUNK, :GATE)

  # A hook for the push to +remote+, reading git's lines from +input+ and
  # writing what it reports to +err+. +bundle_path+ is the folder of the
  # gems, outside the repository, which later runs reuse.
  def initialize(remote:, input:, err:, shell:, bundle_path:)
    @remote = remote
    @input = input
    @err = err
    @shell = shell
    @bundle_path = bundle_path
  end

  # Checks the push and returns the hook's exit status: 0 to let it go, 1 to
  # refuse it.
  def run
    pushed = refs.reject { |ref| ref.deletion? || ref.tag? }
    return 0 if pushed.empty?

    ensure_checked_out(pushed)
    (steps(pushed).all? { |step| passes?(step) }) ? 0 : 1
  rescue Refusal => e
    @err.puts("pre-push: #{e.message}")
    1
  end

  # The commands that the hook runs: the install of the gems, which never
  # rewrites the lockfile, and the gate for each commit that the push replaces.
  # The Ruby and the tools are the ones that the hook's `mise x` installed.
  private def steps(pushed)
    gems = { BUNDLE_PATH: @bundle_path }
    greens = pushed.map { |ref| green(ref) }
    greens.uniq!
    gates = greens.map { |green| Step.new(["bundle", "exec", "rake", "#{GATE}[#{green}]"], gems) }
    [Step.new(%w[bundle install], gems.merge(BUNDLE_FROZEN: "true")), *gates]
  end

  private def green(ref) = ref.new? ? "#{@remote}/#{TRUNK}" : ref.remote_oid

  private def refs = @input.each_line.map { |line| Ref.parse(line) }

  private def ensure_checked_out(pushed)
    head = @shell.capture("git", "rev-parse", "HEAD")
    pushed.each do |ref|
      next if ref.local_oid == head

      message = "#{ref.local_ref} is at #{ref.local_oid}, but #{head} is checked out, and the gate reads the " \
        "checkout. Check it out and push again."
      raise(Refusal, message)
    end
    ensure_clean
  end

  private def ensure_clean
    return if @shell.capture("git", "status", "--porcelain") == ""

    message = "the folder has changes that no commit holds, and the gate would read them. Commit or remove " \
      "them and push again."
    raise(Refusal, message)
  end

  private def passes?(step)
    @shell.succeeds?(step) || begin
      @err.puts("pre-push: #{step.command.join(' ')} failed, so the push is refused.")
      false
    end
  end
end

if $PROGRAM_NAME == __FILE__
  root = File.expand_path("..", File.dirname(__FILE__))
  exit(
    PrePush.new(
      remote: ARGV.fetch(0, "origin"),
      input: $stdin,
      err: $stderr,
      shell: PrePush::Shell.outside_repository(root),
      bundle_path: ENV.fetch("BUNDLE_PATH") { File.join(Dir.home, ".cache", "pym-pre-push", "bundle") }
    ).run
  )
end
