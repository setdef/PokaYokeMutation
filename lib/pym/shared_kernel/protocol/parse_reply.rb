# frozen_string_literal: true

module PokaYokeMutation
  module SharedKernel
    module Protocol
      module ParseReply
        VALID = "1"
        VERDICTS = { true => VALID, false => "0" }.freeze
        LINE = /\A[01]*\z/
        private_constant(:VALID, :VERDICTS, :LINE)

        def self.verdict(valid)
          VERDICTS[valid]
        end

        def self.read(line, count)
          verdicts = line.chomp
          unless verdicts.size == count && LINE.match?(verdicts)
            raise(ArgumentError, "Not #{count} verdict(s): #{line.strip}")
          end

          verdicts.each_char.map { |verdict| verdict == VALID }
        end
      end
    end
  end
end
