class Importers::ImportFeats < ApplicationOperation
  def call
    feat_types = FeatType.all.index_by(&:title)

    Feat.transaction do
      CSV.foreach(file_path, headers: true, header_converters: :symbol) do |row|
        Feat.create!(
          title: row[:title],
          original_title: row[:original_title],
          category: row[:category],
          feat_type: feat_types.fetch(Feat::CATEGORY_FEAT_TYPES.fetch(row[:category])),
          description: row[:description],
          published_at: row[:published_at],
          created_at: row[:created_at],
          updated_at: row[:updated_at],
          created_by: created_by
        )
      end
    end

    true
  end

  def initialize(file_path: "db/seeds/data/feats_2024_09_25.csv", created_by: AdminUser.system_user)
    @file_path = file_path
    @created_by = created_by
  end

  private

  attr_reader :file_path
  attr_reader :created_by
end
