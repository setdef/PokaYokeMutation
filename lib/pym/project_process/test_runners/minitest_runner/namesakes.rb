# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    module TestRunners
      class MinitestRunner
        class Namesakes
          def initialize(methods)
            @methods = methods
            poka_yokes = methods.map(&:poka_yoke)
            places = poka_yokes.map { |poka_yoke| [poka_yoke.id, poka_yoke.file] }
            @ids = poka_yokes.map(&:id).tally
            @places = places.tally
          end

          def told_apart
            @methods.map { |method| apart?(method.poka_yoke) ? method.located : method }
          end

          private def apart?(poka_yoke)
            id = poka_yoke.id
            @ids[id] > 1 && @places[[id, poka_yoke.file]] == 1
          end
        end
      end
    end
  end
end
