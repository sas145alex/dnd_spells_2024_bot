module BotCommands
  class FeatFilters
    # The values a filter dimension offers, in display order, as [value, label] pairs (value is the
    # string stored in State and sent in callback_data). `only:` limits the list to the given
    # values — used to label what is selected, which may no longer occur among published feats.
    class Values < ApplicationOperation
      FIRST_LEVEL = 1

      def initialize(dimension, only: nil)
        @dimension = dimension
        @only = only&.map(&:to_s)
      end

      def call
        pairs = case dimension
        when "type" then records(FeatType.ordered, :feat_type_id).map { |type| [type.id.to_s, type.title] }
        when "source" then records(Source.ordered, :source_id).map { |source| [source.id.to_s, source_label(source)] }
        when "group" then records(FeatGroup.ordered, :feat_group_id).map { |group| [group.id.to_s, group.title] }
        when "ability" then Characteristic.ordered.map { |characteristic| [characteristic.id.to_s, characteristic.title] }
        when "req" then requirement_pairs
        when "level" then level_pairs
        else []
        end
        only ? pairs.select { |value, _| value.in?(only) } : pairs
      end

      def self.level_label(level)
        "#{level}-й уровень"
      end

      private

      attr_reader :dimension, :only

      # Only what published feats use, unless labelling a selection.
      def records(scope, foreign_key)
        only ? scope.where(id: only) : scope.where(id: published_feats.select(foreign_key))
      end

      def source_label(source)
        [source.icon, source.title].compact.join(" ")
      end

      def requirement_pairs
        [::Feat::NO_REQUIREMENTS, *::Feat::REQUIREMENT_KINDS].map do |kind|
          label = ::Feat.human_enum_names(:requirement, kind)
          [kind, [FeatDecorator::REQUIREMENT_ICONS[kind], label].compact.join(" ")]
        end
      end

      # Level 1 plus every distinct requirement; "available at N" is min_level ≤ N.
      def level_pairs
        levels = only ? only.map(&:to_i) : [FIRST_LEVEL] + published_feats.where.not(min_level: nil).distinct.pluck(:min_level)
        levels.uniq.sort.map { |level| [level.to_s, self.class.level_label(level)] }
      end

      def published_feats
        ::Feat.published.unscope(:order)
      end
    end
  end
end
