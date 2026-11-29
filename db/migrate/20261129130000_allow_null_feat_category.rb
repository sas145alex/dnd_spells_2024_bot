# Feat#category is ignored by the model now (feat_type replaced it); the column itself is dropped
# in a follow-up once every environment runs code that no longer writes it.
class AllowNullFeatCategory < ActiveRecord::Migration[8.1]
  def change
    change_column_null :feats, :category, true
  end
end
