class RemoveCategoryFromFeats < ActiveRecord::Migration[8.1]
  def change
    remove_column :feats, :category, :string
  end
end
