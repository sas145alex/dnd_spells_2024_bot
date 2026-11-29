# Mirrors the rows db/migrate/20261129120000_create_feat_taxonomy.rb inserts: an empty database
# loads schema.rb, which carries no data from that migration.
sources = [
  {code: "core2024", title: "Основные книги 2024", icon: nil, books: "Книга игрока, Руководство мастера, Бестиарий (2024)"},
  {code: "forgotten_realms", title: "Забытые Королевства", icon: "🐉", books: "Heroes of Faerûn, Adventures in Faerûn, Astarion's Book of Hungers, D&D Beyond Drops"},
  {code: "eberron", title: "Эберрон", icon: "🤖", books: "Eberron: Forge of the Artificer, Exploring Eberron (2024)"},
  {code: "ravenloft", title: "Равенлофт", icon: "🧛‍♂️", books: "Ravenloft: The Horrors Within"},
  {code: "lorwyn", title: "Лорвин", icon: "🧚", books: "Lorwyn: First Light"},
  {code: "unearthed_arcana", title: "Unearthed Arcana", icon: "🧪", books: "плейтесты 2024–2026, правила могут измениться"},
  {code: "third_party", title: "Сторонние материалы", icon: "3️⃣", books: "The Griffon's Saddlebag (D&D Beyond)"},
  {code: "legacy2014", title: "Книги 2014", icon: "🕸", books: "материалы 2014 года, ещё не вышедшие в версии 2024"}
]

feat_types = [
  "Общая черта",
  "Черта происхождения",
  "Черта боевого стиля",
  "Эпический дар",
  "Черта драконьей метки",
  "Тёмный дар",
  "Черта планарного договора",
  "Черта пути"
]

pp "Performing - #{__FILE__}"

pp "Before count = #{Source.count} sources, #{FeatType.count} feat types"

if Rails.env.development?
  sources.each.with_index(1) do |attrs, position|
    Source.find_or_create_by!(code: attrs[:code]) do |source|
      source.assign_attributes(attrs.merge(position: position))
    end
  end

  feat_types.each.with_index(1) do |title, position|
    FeatType.find_or_create_by!(title: title) { |feat_type| feat_type.position = position }
  end
end

pp "After count = #{Source.count} sources, #{FeatType.count} feat types"
