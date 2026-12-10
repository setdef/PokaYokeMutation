# frozen_string_literal: true

module PokaYokeMutation
  module LiveLogServer
    class Request < Data.define(:verb, :target, :fields)
      LINE = %r{\A(?<verb>[A-Z]+) (?<target>/\S*) HTTP/1\.[01]\z}
      private_constant(:LINE)

      def self.parse(head)
        first, *rest = head.split("\r\n")
        found = LINE.match(first.to_s)
        found && new(verb: found[:verb], target: found[:target], fields: fields_of(rest))
      end

      def host
        fields["host"]
      end

      def origin
        fields["origin"]
      end

      def refusal(address)
        return "405 Method Not Allowed" unless verb == "GET"
        # Against DNS rebinding: a page of another site whose name resolves to this address sends
        # its own name as the host, and its own origin.
        return "403 Forbidden" unless host == address && [nil, "http://#{address}"].include?(origin)

        nil
      end

      def self.fields_of(lines)
        lines.to_h do |line|
          name, value = line.split(":", 2)
          [name.to_s.strip.downcase, value.to_s.strip]
        end
      end
      private_class_method(:fields_of)

      # @dynamic verb, target, fields
    end
  end
end
