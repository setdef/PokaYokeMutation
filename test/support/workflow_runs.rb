# frozen_string_literal: true

require_relative("workflow_expression")

# The runs of a workflow's jobs, as GitHub starts them: one Run for each
# runner a job takes, which is one for each combination of its matrix, and
# for a job that calls a workflow of this repository, the runs of that
# workflow's jobs. A job that calls another repository's workflow has no Run
# here, since its jobs aren't in these files.
#
# A Run has its matrix combination and lists the steps that can start on it: each step whose +if+ comes to
# true, with the matrix of the run and a version for +inputs.version+, or that
# has no +if+. A matrix is either lists of values or +include+, and a job may
# not give +exclude+.
class WorkflowRuns
  # Raised for a matrix that this class has no rule for.
  class Unsupported < StandardError
  end

  # What a job runs on, for how long, which of its steps can start, and the
  # matrix combination it runs for.
  Run = Data.define(:job, :runner, :minutes, :steps, :matrix)
  private_constant(:Run)

  LOCAL_WORKFLOWS = "./.github/workflows/"
  CONDITION = /\A\$\{\{(.*)\}\}\z/m
  private_constant(:LOCAL_WORKFLOWS, :CONDITION)

  # +workflows+ maps each file's name to what YAML.safe_load_file read.
  def initialize(workflows)
    @workflows = workflows
  end

  def of(name)
    @workflows[name]["jobs"].flat_map { |job, body| runs_of(job, body) }
  end

  private def runs_of(job, body)
    uses = body["uses"]
    return of(uses.delete_prefix(LOCAL_WORKFLOWS)) if uses&.start_with?(LOCAL_WORKFLOWS)
    return [] if uses

    combinations(body.dig("strategy", "matrix")).map { |combination| run_of(job, body, combination) }
  end

  private def run_of(job, body, combination)
    context = { matrix: combination.transform_keys(&:to_sym), inputs: { version: "1.2.3" } }
    minutes = body["timeout-minutes"]
    Run.new(
      job:,
      runner: WorkflowExpression.render(body["runs-on"], context),
      minutes: minutes && Integer(WorkflowExpression.render(minutes.to_s, context), 10),
      steps: body["steps"].select { |step| starts?(step, context) },
      matrix: combination
    )
  end

  private def starts?(step, context)
    condition = step["if"]
    return true unless condition

    wrapped = condition.match?(CONDITION) ? condition : "${{ #{condition} }}"
    !["", "false"].include?(WorkflowExpression.render(wrapped, context))
  end

  private def combinations(matrix)
    return [{}] unless matrix
    raise(Unsupported, "A matrix with exclude") if matrix.key?("exclude")

    lists = matrix.except("include")
    return matrix["include"] if lists.empty?
    raise(Unsupported, "A matrix with lists and include") if matrix.key?("include")

    product(lists)
  end

  private def product(lists)
    combined = lists.values.first.product(*lists.values.drop(1))
    combined.map { |values| lists.keys.zip(values).to_h }
  end
end
