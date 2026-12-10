# frozen_string_literal: true

require_relative("../test_helper")

# What a verification's JSON log says of each red rabbit, read for the tests
# that check the judgments of a verification: its status, its controls, and the
# poka-yoke that rejected it.
module RedRabbitJudgments
  # Each red rabbit's status, its controls, and the poka-yoke that rejected it,
  # by the file and line it changes, apart from the red rabbits that `pym`
  # leaves out by the configuration.
  private def judged_by_line(report)
    judged_in_files(report["files"].transform_values { |entry| entry["mutants"] })
  end

  # The same, from the red rabbits of each file, for a test that checks only
  # some of a log's red rabbits.
  private def judged_in_files(red_rabbits_by_file)
    judged = Hash.new { |lines, line| lines[line] = [] }
    red_rabbits_by_file.each do |file, red_rabbits|
      counted(red_rabbits).each { |red_rabbit| judged[[file, line_of(red_rabbit)]] |= [judgment(red_rabbit)] }
    end
    judged.transform_values { |judgments| judgments.sort_by(&:first) }
  end

  private def counted(red_rabbits)
    red_rabbits.reject { |red_rabbit| red_rabbit["status"] == "Ignored" }
  end

  private def line_of(red_rabbit)
    red_rabbit.dig("location", "start", "line")
  end

  private def judgment(red_rabbit)
    red_rabbit.values_at("status", "coveredBy", "killedBy")
  end
end
