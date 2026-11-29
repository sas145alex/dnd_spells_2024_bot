module BotCommands
  class FeatFilters
    # Narrows a feat scope by the session filters: values within a dimension are ORed, dimensions
    # are ANDed.
    class ApplyFilters < ApplicationOperation
      def initialize(scope:, filters: {})
        @scope = scope
        @filters = filters
      end

      def call
        filters.reduce(scope) do |result, (dimension, values)|
          apply(result, dimension, Array(values))
        end
      end

      private

      attr_reader :scope, :filters

      def apply(result, dimension, values)
        return result if values.empty?

        case dimension
        when "type" then result.where(feat_type_id: values)
        when "source" then result.where(source_id: values)
        when "group" then result.where(feat_group_id: values)
        when "ability" then result.where(id: raising_ability(values))
        when "req" then result.merge(with_requirements(values))
        when "level" then result.where(min_level: [nil, ..values.map(&:to_i).max])
        else result
        end
      end

      # A subquery, not a JOIN: a feat raising two of the picked abilities must stay one row, and
      # the page count must not double count it.
      def raising_ability(characteristic_ids)
        Segment
          .where(resource_type: "Feat", attribute_resource_type: "Characteristic", attribute_resource_id: characteristic_ids)
          .select(:resource_id)
      end

      def with_requirements(values)
        kinds = values - [::Feat::NO_REQUIREMENTS]
        conditions = []
        conditions << ::Feat.where("feats.requirement_kinds = '{}'") if values.include?(::Feat::NO_REQUIREMENTS)
        conditions << ::Feat.where("feats.requirement_kinds && ARRAY[?]::varchar[]", kinds) if kinds.any?
        conditions.reduce(:or)
      end
    end
  end
end
