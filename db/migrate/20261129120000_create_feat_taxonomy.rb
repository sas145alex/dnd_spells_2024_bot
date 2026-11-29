class CreateFeatTaxonomy < ActiveRecord::Migration[8.1]
  # Starting reference data. Duplicated on purpose in db/seeds/seeders/feat_taxonomy.rb: an empty
  # database loads schema.rb, which carries no rows from this migration.
  SOURCES = [
    {code: "core2024", title: "Основные книги 2024", icon: nil, books: "Книга игрока, Руководство мастера, Бестиарий (2024)"},
    {code: "forgotten_realms", title: "Забытые Королевства", icon: "🐉", books: "Heroes of Faerûn, Adventures in Faerûn, Astarion's Book of Hungers, D&D Beyond Drops"},
    {code: "eberron", title: "Эберрон", icon: "🤖", books: "Eberron: Forge of the Artificer, Exploring Eberron (2024)"},
    {code: "ravenloft", title: "Равенлофт", icon: "🧛‍♂️", books: "Ravenloft: The Horrors Within"},
    {code: "lorwyn", title: "Лорвин", icon: "🧚", books: "Lorwyn: First Light"},
    {code: "unearthed_arcana", title: "Unearthed Arcana", icon: "🧪", books: "плейтесты 2024–2026, правила могут измениться"},
    {code: "third_party", title: "Сторонние материалы", icon: "3️⃣", books: "The Griffon's Saddlebag (D&D Beyond)"},
    {code: "legacy2014", title: "Книги 2014", icon: "🕸", books: "материалы 2014 года, ещё не вышедшие в версии 2024"}
  ].freeze

  FEAT_TYPES = [
    "Общая черта",
    "Черта происхождения",
    "Черта боевого стиля",
    "Эпический дар",
    "Черта драконьей метки",
    "Тёмный дар",
    "Черта планарного договора",
    "Черта пути"
  ].freeze

  CATEGORY_FEAT_TYPES = {
    "general" => "Общая черта",
    "origin" => "Черта происхождения",
    "fighting_style" => "Черта боевого стиля",
    "epic_boon" => "Эпический дар",
    "dragonmark" => "Черта драконьей метки",
    "dark_gift" => "Тёмный дар"
  }.freeze

  class MigrationSource < ActiveRecord::Base
    self.table_name = "sources"
  end

  class MigrationFeatType < ActiveRecord::Base
    self.table_name = "feat_types"
  end

  def up
    create_table :sources do |t|
      t.string :title, null: false
      t.string :code, null: false
      t.string :icon
      t.text :books
      t.integer :position, null: false, default: 0
      t.timestamps

      t.index :title, unique: true
      t.index :code, unique: true
      t.index :icon, unique: true, where: "icon IS NOT NULL"
    end

    create_table :feat_types do |t|
      t.string :title, null: false
      t.integer :position, null: false, default: 0
      t.timestamps

      t.index :title, unique: true
    end

    create_table :feat_groups do |t|
      t.string :title, null: false
      t.integer :position, null: false, default: 0
      t.timestamps

      t.index :title, unique: true
    end

    change_table :feats, bulk: true do |t|
      t.references :feat_type, foreign_key: true
      t.references :source, foreign_key: true
      t.references :feat_group, foreign_key: true
      t.integer :min_level
      t.string :requirement_kinds, array: true, null: false, default: []
      t.check_constraint "min_level BETWEEN 1 AND 20", name: "feats_min_level_range"
    end

    MigrationSource.reset_column_information
    MigrationFeatType.reset_column_information
    MigrationSource.insert_all!(SOURCES.each_with_index.map { |attrs, index| attrs.merge(position: index + 1) })
    MigrationFeatType.insert_all!(FEAT_TYPES.each_with_index.map { |title, index| {title: title, position: index + 1} })

    CATEGORY_FEAT_TYPES.each do |category, title|
      execute <<~SQL
        UPDATE feats
        SET feat_type_id = (SELECT id FROM feat_types WHERE title = #{connection.quote(title)})
        WHERE category = #{connection.quote(category)}
      SQL
    end
    change_column_null :feats, :feat_type_id, false

    execute "UPDATE characteristics SET title = 'Интеллект' WHERE title = 'Интелект'"
  end

  def down
    change_table :feats, bulk: true do |t|
      t.remove_check_constraint name: "feats_min_level_range"
      t.remove :requirement_kinds, :min_level
      t.remove_references :feat_group, foreign_key: true
      t.remove_references :source, foreign_key: true
      t.remove_references :feat_type, foreign_key: true
    end

    drop_table :feat_groups
    drop_table :feat_types
    drop_table :sources
  end
end
