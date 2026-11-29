# A product line of books marked by one icon in the bot (Эберрон 🤖, Unearthed Arcana 🧪, …), not a
# single book: `books` lists the titles the line covers. Shared by all content, wired to feats for now.
class Source < ApplicationRecord
  VARIATION_SELECTOR = "\u{FE0F}".freeze
  CORE_CODE = "core2024".freeze

  has_many :feats, dependent: :restrict_with_error

  validates :title, presence: true, uniqueness: true
  validates :code, presence: true, uniqueness: true, format: {with: /\A[a-z0-9_]+\z/}
  validate :check_icon_not_reserved
  validate :ensure_icon_unique

  before_validation :strip_attributes

  scope :ordered, -> { order(:position, :title) }

  # The same emoji is stored with or without the U+FE0F presentation selector depending on the
  # keyboard it was typed on, so icons are compared without it.
  def self.normalize_icon(icon)
    icon.to_s.delete(VARIATION_SELECTOR)
  end

  # The icon a title starts with ("🤖 Метка бури" → "🤖"), nil for a title without one.
  def self.leading_icon(title)
    first = title.to_s.lstrip.each_grapheme_cluster.first
    first if first&.match?(/[\p{Extended_Pictographic}\p{So}\u{20E3}]/)
  end

  # Not `find_by_icon`: that name is ActiveRecord's dynamic finder, which compares exactly.
  def self.matching_icon(icon)
    normalized = normalize_icon(icon)
    return if normalized.blank?

    where.not(icon: nil).detect { |source| normalize_icon(source.icon) == normalized }
  end

  def label
    [icon, title].compact.join(" ")
  end

  # "🤖 Метка бури" → "Метка бури" for the Эберрон source; a title starting with another icon (or
  # none) is returned as is.
  def strip_icon_from(title)
    title_icon = self.class.leading_icon(title)
    return title if icon.blank? || title_icon.nil?
    return title unless self.class.normalize_icon(title_icon) == self.class.normalize_icon(icon)

    title.lstrip.delete_prefix(title_icon).lstrip
  end

  private

  def strip_attributes
    self.title = title&.strip
    self.code = code&.strip
    self.icon = icon&.strip.presence
    self.books = books&.strip.presence
  end

  # A source wearing an icon the feat list already uses would be indistinguishable on a button.
  def check_icon_not_reserved
    return if icon.blank?

    normalized = self.class.normalize_icon(icon)
    return unless BotIcons::FEAT_LIST.any? { |reserved| self.class.normalize_icon(reserved) == normalized }

    errors.add(:icon, :reserved, icons: BotIcons::FEAT_LIST.join(" "))
  end

  def ensure_icon_unique
    return if icon.blank?

    errors.add(:icon, :taken) if self.class.where.not(id: id).matching_icon(icon)
  end
end
