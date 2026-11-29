module BotCommands
  class FeatFilters
    # The summary of the applied filters shown above the feat list and the filter menu, in the
    # style of the spell filters. Titles come from the admin, so they are HTML-escaped.
    class DisplayFilters < ApplicationOperation
      VALUE_SEPARATOR = " или ".freeze

      def initialize(filters)
        @filters = filters
      end

      def call
        return "" if filters.blank?

        lines = ["<b>Фильтров выбрано: #{filters.size}</b>"]
        FeatFilters::DIMENSIONS.each_key do |dimension|
          next if filters[dimension].blank?

          lines << "#{lines.size}. <b>#{FeatFilters::DIMENSIONS[dimension]}</b>: <i>#{ERB::Util.html_escape(value_text(dimension))}</i>"
        end
        lines.join("\n")
      end

      private

      attr_reader :filters

      def value_text(dimension)
        if dimension == "level"
          "доступно на #{filters[dimension].first}-м"
        else
          Values.call(dimension, only: filters[dimension]).map(&:last).join(VALUE_SEPARATOR)
        end
      end
    end
  end
end
