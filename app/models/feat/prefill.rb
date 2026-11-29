# One-off initial markup of the structured feat columns (source, type, min_level,
# requirement_kinds) from the title icon and the description header, for a content manager to
# review in the admin afterwards. Dry-run by default; `apply: true` writes. Fills only empty
# fields (and refines the type only while it still is the one the legacy category gave), so a
# second run after manual corrections changes nothing; `overwrite: true` recomputes everything.
class Feat::Prefill < ApplicationOperation
  ORIGIN_TYPE = "Черта происхождения".freeze
  EPIC_BOON_TYPE = "Эпический дар".freeze

  Change = Data.define(:feat, :before, :after)

  Result = Data.define(:applied, :changes, :totals, :anomalies) do
    def report
      lines = []
      lines << (applied ? "ЗАПИСАНО: обновлено черт — #{changes.size}" : "ПРОБНЫЙ ПРОГОН: изменится черт — #{changes.size} (APPLY=1 — записать)")
      changes.each do |change|
        diff = change.after.map { |attribute, value| "#{attribute} #{change.before[attribute].inspect} → #{value.inspect}" }
        lines << "  ##{change.feat.id} #{change.feat.title}: #{diff.join('; ')}"
      end
      lines << ""
      lines << "Итоги (черт: #{totals[:count]}):"
      lines << "  Уровень: #{totals[:levels].map { |level, count| "#{level || 'без уровня'} → #{count}" }.join(', ')}"
      lines << "  Виды требований: #{totals[:kinds].map { |kind, count| "#{kind} #{count}" }.join(', ')}"
      lines << "  Типы: #{totals[:types].map { |type, count| "#{type} #{count}" }.join(', ')}"
      lines << "  Источники: #{totals[:sources].map { |source, count| "#{source || 'без источника'} #{count}" }.join(', ')}"
      lines << ""
      lines << "Аномалии — проверить в админке:"
      anomalies.each do |title, feats|
        lines << "  #{title}: #{feats.size}"
        feats.each { |line| lines << "    #{line}" }
      end
      lines.join("\n")
    end
  end

  ANOMALY_TITLES = {
    feat_without_level: "Требует черту, но без требования уровня",
    origin_raising_ability: "Черта происхождения повышает характеристику (проверить тип и уровень)",
    epic_boon_without_ability: "Эпический дар без сегмента характеристики (добавить сегменты)",
    unrecognized: "Неизвестный значок или нераспознанный текст шапки"
  }.freeze

  def initialize(apply: false, overwrite: false, scope: Feat.all, updated_by: AdminUser.system_user)
    @apply = apply
    @overwrite = overwrite
    @scope = scope
    @updated_by = updated_by
  end

  def call
    changes = []
    processed = []
    anomalies = ANOMALY_TITLES.values.index_with { [] }

    Feat.transaction do
      scope.includes(:feat_type, :source).order(:id).each do |feat|
        parsed = Feat::HeaderParser.call(feat.description)
        before = feat.attributes.slice(*tracked_attributes)
        feat.assign_attributes(new_attributes(feat, parsed, anomalies))

        if feat.changed?
          after = feat.changes.transform_values(&:last).slice(*tracked_attributes)
          changes << Change.new(feat: feat, before: before, after: describe(after))
          if apply
            feat.updated_by = updated_by
            feat.save!
          end
        end

        collect_anomalies(feat, parsed, anomalies)
        processed << feat
      end
    end

    # A dry run keeps the assigned (unsaved) values in memory, so both modes report the figures
    # the feats will have once the markup is in place.
    Result.new(applied: apply, changes: changes, totals: totals(processed), anomalies: anomalies)
  end

  private

  attr_reader :apply, :overwrite, :scope, :updated_by

  def tracked_attributes
    %w[source_id feat_type_id min_level requirement_kinds]
  end

  def new_attributes(feat, parsed, anomalies)
    attributes = {}

    if feat.source_id.nil? || overwrite
      source = source_for(feat.title)
      if source
        attributes[:source] = source
      else
        anomalies[ANOMALY_TITLES[:unrecognized]] << "##{feat.id} #{feat.title}: неизвестный значок #{Source.leading_icon(feat.title)}"
      end
    end

    type = parsed[:type_title] && feat_types[parsed[:type_title]]
    attributes[:feat_type] = type if type && (overwrite || feat.feat_type_id == default_type_id(feat))
    attributes[:min_level] = parsed[:min_level] if feat.min_level.nil? || overwrite
    attributes[:requirement_kinds] = parsed[:requirement_kinds] if feat.requirement_kinds.empty? || overwrite
    attributes
  end

  def source_for(title)
    icon = Source.leading_icon(title)
    return core_source if icon.nil?

    sources.detect { |source| source.icon.present? && Source.normalize_icon(source.icon) == Source.normalize_icon(icon) }
  end

  def default_type_id(feat)
    feat_types[Feat::CATEGORY_FEAT_TYPES[legacy_categories[feat.id]]]&.id
  end

  # The model ignores `category` (feat_type replaced it), but the column still holds the value the
  # type started from, which tells an untouched type from one a person already corrected.
  def legacy_categories
    @legacy_categories ||= Feat.unscoped.pluck(:id, Arel.sql("feats.category")).to_h
  end

  def collect_anomalies(feat, parsed, anomalies)
    label = "##{feat.id} #{feat.title}"
    type_title = feat.feat_type&.title

    if feat.requirement_kinds.include?("feat") && feat.min_level.nil?
      anomalies[ANOMALY_TITLES[:feat_without_level]] << label
    end
    if type_title == ORIGIN_TYPE && raising_ability_ids.include?(feat.id)
      anomalies[ANOMALY_TITLES[:origin_raising_ability]] << label
    end
    if type_title == EPIC_BOON_TYPE && !raising_ability_ids.include?(feat.id)
      anomalies[ANOMALY_TITLES[:epic_boon_without_ability]] << label
    end
    if parsed[:unclassified].any?
      anomalies[ANOMALY_TITLES[:unrecognized]] << "#{label}: #{parsed[:unclassified].join(' | ')}"
    end
    if parsed[:type_title] && !feat_types.key?(parsed[:type_title])
      anomalies[ANOMALY_TITLES[:unrecognized]] << "#{label}: нет типа «#{parsed[:type_title]}»"
    end
  end

  def describe(attributes)
    attributes.to_h do |attribute, value|
      case attribute
      when "source_id" then [attribute, sources.detect { |source| source.id == value }&.code]
      when "feat_type_id" then [attribute, feat_types.values.detect { |type| type.id == value }&.title]
      else [attribute, value]
      end
    end
  end

  def totals(feats)
    {
      count: feats.size,
      levels: feats.group_by(&:min_level).transform_values(&:size).sort_by { |level, _| level.to_i },
      kinds: kinds_totals(feats),
      types: feats.group_by { |feat| feat.feat_type&.title }.transform_values(&:size).sort_by { |_, count| -count },
      sources: feats.group_by { |feat| feat.source&.code }.transform_values(&:size).sort_by { |_, count| -count }
    }
  end

  def kinds_totals(feats)
    counts = Feat::REQUIREMENT_KINDS.index_with { |kind| feats.count { |feat| feat.requirement_kinds.include?(kind) } }
    counts.merge(Feat::NO_REQUIREMENTS => feats.count { |feat| feat.requirement_kinds.empty? }).sort_by { |_, count| -count }
  end

  def raising_ability_ids
    @raising_ability_ids ||= Segment
      .where(resource_type: "Feat", attribute_resource_type: "Characteristic")
      .distinct
      .pluck(:resource_id)
      .to_set
  end

  def sources
    @sources ||= Source.ordered.to_a
  end

  def core_source
    @core_source ||= sources.detect { |source| source.code == Source::CORE_CODE }
  end

  def feat_types
    @feat_types ||= FeatType.all.index_by(&:title)
  end
end
