module BotCommands
  class FeatFilters
    # The feat filters a user has picked, kept in the Telegram session between section visits:
    # {"source" => ["3", "4"], "level" => ["8"]}. Every dimension holds a list of string values
    # (OR within a dimension); `level` holds at most one. Read through a sanitizer, so a value that
    # no longer exists (a deleted type, a renamed kind) or a foreign key in the session never
    # reaches a query.
    class State
      KEY = "feat_filters".freeze
      SINGLE_VALUE_DIMENSIONS = %w[level].freeze
      RECORD_DIMENSIONS = {
        "type" => "FeatType",
        "source" => "Source",
        "group" => "FeatGroup",
        "ability" => "Characteristic"
      }.freeze

      def initialize(session)
        @session = session
        @data = sanitize(session[KEY])
      end

      def selected(dimension)
        data.fetch(dimension, [])
      end

      def active?
        data.any?
      end

      def count
        data.size
      end

      def to_h
        data.deep_dup
      end

      def toggle(dimension, value)
        value = value.to_s
        return false unless valid_value?(dimension, value)

        values = selected(dimension)
        data[dimension] = if values.include?(value)
          values - [value]
        elsif dimension.in?(SINGLE_VALUE_DIMENSIONS)
          [value]
        else
          values + [value]
        end
        data.delete(dimension) if data[dimension].empty?
        true
      end

      def clear(dimension)
        data.delete(dimension)
      end

      def reset
        data.clear
      end

      # Reassigns the whole value (never mutates the loaded hash in place) and drops the key once
      # nothing is selected, so an idle user carries no filter state in the session.
      def save!
        if data.empty?
          session.delete(KEY)
        else
          session[KEY] = to_h
        end
      end

      private

      attr_reader :session, :data

      def sanitize(raw)
        return {} unless raw.is_a?(Hash)

        raw.each_with_object({}) do |(dimension, values), result|
          dimension = dimension.to_s
          next unless dimension.in?(FeatFilters::DIMENSIONS.keys)

          kept = known_values(dimension, Array(values).map(&:to_s).uniq)
          kept = kept.last(1) if dimension.in?(SINGLE_VALUE_DIMENSIONS)
          result[dimension] = kept if kept.any?
        end
      end

      def valid_value?(dimension, value)
        dimension.in?(FeatFilters::DIMENSIONS.keys) && known_values(dimension, [value]).any?
      end

      def known_values(dimension, values)
        return [] if values.empty?

        case dimension
        when "req"
          values & [::Feat::NO_REQUIREMENTS, *::Feat::REQUIREMENT_KINDS]
        when "level"
          values.select { |value| value.match?(/\A\d+\z/) && value.to_i.in?(1..20) }
        else
          ids = values.select { |value| value.match?(/\A\d+\z/) }
          existing = RECORD_DIMENSIONS.fetch(dimension).constantize.where(id: ids).pluck(:id).map(&:to_s)
          values & existing
        end
      end
    end
  end
end
