ActiveAdmin.register FeatGroup do
  config.sort_order = "position_asc"

  index do
    selectable_column
    id_column
    column :position
    column :title
    column(:feats) { |resource| resource.feats.size }
    actions
  end

  filter :title

  show do
    attributes_table_for(resource) do
      row :id
      row :position
      row :title
      row(:feats) { resource.feats.count }
      row :created_at
      row :updated_at
    end
  end

  form do |f|
    f.semantic_errors
    f.inputs do
      f.input :title
      f.input :position
    end
    f.actions
  end

  controller do
    def scoped_collection
      super.includes(:feats)
    end
  end

  permit_params :title, :position
end
