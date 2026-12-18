# plan.rb SIZE REP: the measure specs of one quiet run, in an order that rotates by repetition.
size, rep = ARGV.fetch(0), Integer(ARGV.fetch(1))
base = [%w[pym static], %w[strykerjs static], %w[strykernet static], %w[stryker4s static], %w[pym ignore-static], %w[strykerjs ignore-static]]
order = base.rotate((2 * (rep - 1)) % base.size)
puts order.map { |tool, config| "#{tool}:#{size}:#{config}:#{rep}" }.join(" ")
