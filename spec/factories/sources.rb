FactoryBot.define do
  factory :source do
    sequence(:title) { |n| "Источник #{n}" }
    sequence(:code) { |n| "source_#{n}" }
    sequence(:position)

    trait :with_icon do
      # Animal emoji from U+1F400 on: unique per record and never one of Source::RESERVED_ICONS.
      sequence(:icon) { |n| (0x1F400 + (n % 60)).chr(Encoding::UTF_8) }
    end
  end
end
