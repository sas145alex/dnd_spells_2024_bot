FactoryBot.define do
  factory :feat_group do
    sequence(:title) { |n| "Группа черт #{n}" }
    sequence(:position)
  end
end
