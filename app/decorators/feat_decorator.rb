class FeatDecorator < ApplicationDecorator
  # Kinds without an icon (martial, setting) stay off the button; the order is the display order.
  REQUIREMENT_ICONS = {
    "ability_score" => "🔢",
    "spellcasting" => "🪄",
    "proficiency" => "🛡️",
    "species" => "🧬",
    "feat" => "🔗"
  }.freeze

  def title
    str = ""
    str.concat(object.title) if object.title.present?
    str.concat(" [#{object.original_title}]") if object.original_title.present?
    str
  end

  def global_search_title
    "[#{object.class.model_name.human}] #{object.title.capitalize}"
  end

  def requirement_icons
    REQUIREMENT_ICONS.filter_map { |kind, icon| icon if object.requirement_kinds.include?(kind) }
  end
end
