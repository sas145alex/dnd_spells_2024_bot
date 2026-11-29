class Segment < ApplicationRecord
  belongs_to :resource, polymorphic: true
  belongs_to :attribute_resource, polymorphic: true

  scope :feat_abilities, -> { where(resource_type: "Feat", attribute_resource_type: "Characteristic") }
end
