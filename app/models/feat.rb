class Feat < ApplicationRecord
  include Multisearchable
  include Publishable
  include Mentionable
  include Segmentable
  include WhoDidItable
  include PgSearch::Model

  # Replaced by feat_type; the column is dropped once production stops reading it.
  self.ignored_columns += %w[category]

  # What a feat's prerequisite is about, as printed in its header. Order is the display order:
  # ability_score = an ability score of 13+, spellcasting = Spellcasting / Pact Magic,
  # martial = Fighting Style / Weapon Mastery, proficiency = armor, shield or weapon training,
  # species = a specific species, feat = another feat (a specific one, any of a group, N of a group),
  # setting = a campaign in a given setting. Prohibitions ("can't have another …") are not kinds.
  LEVELS = (1..20)
  REQUIREMENT_KINDS = %w[ability_score spellcasting martial proficiency species feat setting].freeze
  # A filter value (not a stored kind) matching feats whose requirement_kinds is empty.
  NO_REQUIREMENTS = "none".freeze
  REQUIREMENT_FILTER_VALUES = [NO_REQUIREMENTS, *REQUIREMENT_KINDS].freeze
  # The legacy `category` value → the FeatType it starts as (CSV import, prefill).
  CATEGORY_FEAT_TYPES = {
    "general" => "Общая черта",
    "origin" => "Черта происхождения",
    "fighting_style" => "Черта боевого стиля",
    "epic_boon" => "Эпический дар",
    "dragonmark" => "Черта драконьей метки",
    "dark_gift" => "Тёмный дар"
  }.freeze

  belongs_to :feat_type
  belongs_to :source, optional: true
  belongs_to :feat_group, optional: true

  validates :title, presence: true
  validates :title, length: {minimum: 3, maximum: 250}, allow_blank: true
  validates :description, presence: true, if: :published?
  validates :description,
    length: {minimum: 5, maximum: 5000},
    if: :published?,
    allow_blank: true
  validates :min_level, numericality: {only_integer: true, in: LEVELS}, allow_nil: true
  validate :check_requirement_kinds_known

  scope :ordered, -> { order(:title) }
  # Feats matching any of the given kinds; NO_REQUIREMENTS matches an empty requirement_kinds.
  scope :with_requirement_kind, ->(kinds) do
    kinds = Array(kinds).map(&:to_s)
    stored_kinds = kinds - [NO_REQUIREMENTS]
    conditions = []
    conditions << where("feats.requirement_kinds = '{}'") if kinds.include?(NO_REQUIREMENTS)
    conditions << where("feats.requirement_kinds && ARRAY[?]::varchar[]", stored_kinds) if stored_kinds.any?
    conditions.reduce(:or)
  end

  # Prepended so it runs before Multisearchable#regenerate_searchable_columns: the search index
  # must be built from the title without the icon.
  before_validation :strip_source_icon_from_title, prepend: true
  before_validation :strip_title
  before_validation :strip_original_title
  before_validation :normalize_requirement_kinds

  def self.ransackable_associations(auth_object = nil)
    %w[created_by updated_by source feat_type feat_group]
  end

  def self.ransackable_scopes(auth_object = nil)
    %i[with_requirement_kind]
  end

  def long_description?
    description.size >= DESCRIPTION_LIMIT
  end

  private

  # The source used to be marked by an emoji typed into the title; the bot now renders it from
  # `source`, so a leftover copy in the title would show twice.
  def strip_source_icon_from_title
    self.title = source.strip_icon_from(title) if source && title
  end

  def strip_title
    self.title = title&.strip
  end

  def strip_original_title
    self.original_title = original_title&.strip
  end

  # The admin check boxes submit a hidden "" so the last box can be unticked.
  def normalize_requirement_kinds
    kinds = Array(requirement_kinds).map(&:to_s).compact_blank.uniq
    self.requirement_kinds = kinds.sort_by { |kind| REQUIREMENT_KINDS.index(kind) || REQUIREMENT_KINDS.size }
  end

  def check_requirement_kinds_known
    unknown = requirement_kinds - REQUIREMENT_KINDS
    errors.add(:requirement_kinds, :inclusion) if unknown.any?
  end
end
