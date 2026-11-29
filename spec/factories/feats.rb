FactoryBot.define do
  factory :feat do
    title { FFaker::Name.name }
    description { FFaker::Lorem.sentence }
    category { Feat.categories.keys.first }
    association :feat_type
  end
end
