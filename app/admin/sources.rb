ActiveAdmin.register Source do
  config.sort_order = "position_asc"

  index do
    selectable_column
    id_column
    column :position
    column :icon
    column :title
    column :code
    column :books
    column(:feats) { |resource| resource.feats.size }
    actions
  end

  filter :title
  filter :code
  filter :icon

  show do
    attributes_table_for(resource) do
      row :id
      row :position
      row :icon
      row :title
      row :code
      row :books
      row(:feats) { resource.feats.count }
      row :created_at
      row :updated_at
    end
  end

  form do |f|
    f.semantic_errors
    f.inputs do
      f.input :title
      f.input :code, hint: "Латиница, цифры и _; стабильный ключ для кода и сидов"
      f.input :icon, hint: "Значок на кнопках бота; пусто — без значка"
      f.input :books, as: :text, input_html: {rows: 3}, hint: "Книги линейки — выводятся в «ℹ️ Значки»"
      f.input :position
    end
    f.actions
  end

  controller do
    def scoped_collection
      super.includes(:feats)
    end
  end

  permit_params :title, :code, :icon, :books, :position
end
