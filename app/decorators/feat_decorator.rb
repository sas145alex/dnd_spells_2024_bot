class FeatDecorator < ApplicationDecorator
  CARD_HEADER_SEPARATOR = " · ".freeze

  def source_icon
    object.source&.icon
  end

  def title
    str = [source_icon, object.title.presence].compact.join(" ")
    str.concat(" [#{object.original_title}]") if object.original_title.present?
    str
  end

  # "[4] 🤖 Старшая метка бури 🔗" — what a row of the feat list shows without opening the card.
  def list_title
    level = "[#{object.min_level}]" if object.min_level
    [level, source_icon, object.title, *requirement_icons].compact.join(" ")
  end

  def global_search_title
    [
      "[#{object.class.model_name.human}]",
      source_icon,
      object.title.to_s.capitalize
    ].compact.join(" ")
  end

  def requirement_icons
    BotIcons::FEAT_REQUIREMENTS.filter_map { |kind, icon| icon if object.requirement_kinds.include?(kind) }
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
