FactoryBot.define do
  factory :feat_type do
    sequence(:title) { |n| "Тип черты #{n}" }
    sequence(:position)
  end
end
