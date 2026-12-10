# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module Templates
        module TiltFile
          def read_template_file
            # Tilt reads the file here only when no block gives it the text,
            # and it knows the file's path, which tells two templates with the
            # same text apart.
            text = super
            Templates.text(text, file, "#{self.class.name}#read_template_file") || text
          end
        end
      end
    end
  end
end
