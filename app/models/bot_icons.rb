# Icons the bot puts on buttons and screens. The UI constants point here, and so does
# Source#check_icon_not_reserved: a source icon sits on the same feat button, so it must not
# repeat one the list already uses — and both sides read the same values without depending on
# each other.
module BotIcons
  FAVORITE = "⭐".freeze
  SELECTED = "✅".freeze
  RESET = "🚫".freeze
  FILTERS = "📃".freeze
  LEGEND = "ℹ️".freeze

  # Feat prerequisites shown on list buttons, in display order; kinds without an icon (martial,
  # setting) stay off the button.
  FEAT_REQUIREMENTS = {
    "ability_score" => "🔢",
    "spellcasting" => "🪄",
    "proficiency" => "🛡️",
    "species" => "🧬",
    "feat" => "🔗"
  }.freeze

  # Everything the feat list shows next to a source icon.
  FEAT_LIST = [*FEAT_REQUIREMENTS.values, FAVORITE, SELECTED, RESET, FILTERS, LEGEND].freeze
end
