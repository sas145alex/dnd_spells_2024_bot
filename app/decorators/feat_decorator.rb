class FeatDecorator < ApplicationDecorator
  # Kinds without an icon (martial, setting) stay off the button; the order is the display order.
  REQUIREMENT_ICONS = {
    "ability_score" => "🔢",
    "spellcasting" => "🪄",
    "proficiency" => "🛡️",
    "species" => "🧬",
    "feat" => "🔗"
  }.freeze
  CARD_HEADER_SEPARATOR = " · ".freeze

  def source_icon
    object.source&.icon
  end

  # Until `feats:strip_source_icons` has run, a title may still carry the icon `source` renders.
  def plain_title
    object.source ? object.source.strip_icon_from(object.title.to_s) : object.title.to_s
  end

  def title
    str = [source_icon, plain_title.presence].compact.join(" ")
    str.concat(" [#{object.original_title}]") if object.original_title.present?
    str
  end

  # "[4] 🤖 Старшая метка бури 🔗" — what a row of the feat list shows without opening the card.
  def list_title
    level = "[#{object.min_level}]" if object.min_level
    [level, source_icon, plain_title, *requirement_icons].compact.join(" ")
  end

  def global_search_title
    [
      "[#{object.class.model_name.human}]",
      source_icon,
      plain_title.capitalize
    ].compact.join(" ")
  end

  def requirement_icons
    REQUIREMENT_ICONS.filter_map { |kind, icon| icon if object.requirement_kinds.include?(kind) }
  end

  # "Общая черта · Эберрон · Драконьи метки"; the parts a feat lacks are left out.
  def card_header
    [object.feat_type&.title, object.source&.title, object.feat_group&.title].compact_blank.join(CARD_HEADER_SEPARATOR)
  end

  def description_for_telegram
    return if object.description.blank?

    @description_for_telegram ||= begin
      lines = ["<b>#{h.html_escape(title)}</b>"]
      lines << "<i>#{h.html_escape(card_header)}</i>" if card_header.present?
      lines << ""
      lines << h.markdown_to_telegram_markdown(object.description).strip
      lines.join("\n")
    end
  end
end
