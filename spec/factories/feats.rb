FactoryBot.define do
  factory :feat do
    title { FFaker::Name.name }
    description { FFaker::Lorem.sentence }
    association :feat_type
  end
end
