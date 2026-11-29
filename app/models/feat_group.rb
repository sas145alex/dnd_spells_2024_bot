# An explicit set of related feats (a faction, a planar pact chain, a path, the dragonmarks…),
# assigned by hand in the admin.
class FeatGroup < ApplicationRecord
  has_many :feats, dependent: :restrict_with_error

  validates :title, presence: true, uniqueness: true

  before_validation :strip_title

  scope :ordered, -> { order(:position, :title) }

  def self.ransackable_associations(auth_object = nil)
    []
  end

  private

  def strip_title
    self.title = title&.strip
  end
end
