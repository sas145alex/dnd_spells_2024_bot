ActiveAdmin.register Feat do
  scope :published, ->(scope) { scope.published }
  scope :not_published, ->(scope) { scope.not_published }

  index do
    selectable_column
    id_column
    column :category
    column :feat_type
    column :source do |resource|
      [resource.source&.icon, resource.source&.title].compact.join(" ")
    end
    column :feat_group
    column :title
    column :min_level
    column :requirement_kinds do |resource|
      resource.decorate.requirement_icons.join(" ")
    end
    column :published_at
    column :created_at
    actions defaults: false do |resource|
      links = []
      links << link_to(
        "Show",
        resource_path(resource),
        class: "btn btn-primary"
      )
      links << link_to(
        "Edit",
        edit_resource_path(resource),
        class: "btn btn-primary"
      )
      links << link_to(
        "Delete",
        resource_path(resource),
        method: :delete,
        data: {confirm: "Are you sure?"},
        class: "btn btn-danger"
      )
      links.join(" ").html_safe
    end
  end

  filter :id
  filter :category, as: :select, collection: Feat.categories
  filter :feat_type, as: :select, collection: -> { FeatType.ordered }
  filter :source, as: :select, collection: -> { Source.ordered }
  filter :source_id_null, as: :boolean, label: "Без источника"
  filter :feat_group, as: :select, collection: -> { FeatGroup.ordered }
  filter :min_level
  filter :with_requirement_kind,
    as: :select,
    label: "Вид требования",
    collection: -> { Feat.human_enum_names(:requirement) }
  filter :title
  filter :original_title
  filter :description
  filter :published_at
  filter :created_at
  filter :created_by, as: :select, collection: -> { admins_for_select }
  filter :updated_by, as: :select, collection: -> { admins_for_select }

  show do
    attributes_table_for(resource) do
      row :id
      row :category
      row :feat_type
      row :source
      row :feat_group
      row :min_level
      row :requirement_kinds do
        resource.requirement_kinds.map { |kind| Feat.human_enum_names(:requirement, kind) }.join(", ")
      end
      row :title
      row :original_title
      row :description do
        markdown_to_html(resource.description)
      end
      row :length do
        render partial: "description_length_badge", locals: {resource: resource, method: :description}
      end
      row :published_at do
        render partial: "published_badge", locals: {resource: resource}
      end
      row :created_at
      row :updated_at
      row :created_by
      row :updated_by
    end

    render "mentions"
    render "segments"

    div do
      if resource.published?
        link_to "Unpublish", unpublish_admin_feat_path(resource), class: "btn btn-primary"
      else
        link_to "Publish", publish_admin_feat_path(resource), class: "btn btn-primary"
      end
    end
  end

  form do |f|
    f.semantic_errors
    f.inputs do
      f.input :category, as: :select, collection: f.object.class.categories
      f.input :feat_type, as: :select, collection: FeatType.ordered, include_blank: false
      f.input :source, as: :select, collection: Source.ordered
      f.input :feat_group, as: :select, collection: FeatGroup.ordered
      f.input :min_level
      f.input :requirement_kinds,
        as: :check_boxes,
        collection: Feat::REQUIREMENT_KINDS.map { |kind| [Feat.human_enum_names(:requirement, kind), kind] }
      f.input :title
      f.input :original_title
      f.input :description,
        label: "Description (#{Feat::DESCRIPTION_FORMAT})",
        as: :simplemde_editor,
        input_html: {rows: 12, style: "height:auto"}

      li "Published at #{f.object.published_at}" if f.object.published?
      li "Created at #{f.object.created_at}" unless f.object.new_record?
    end

    panel "Mentions" do
      render partial: "mentions_form", locals: {f: f}
    end

    panel "Segments" do
      render partial: "segments_form", locals: {f: f}
    end

    f.actions do
      f.add_create_another_checkbox
      f.action :submit
      f.cancel_link
    end

    unless f.object.new_record?
      f.actions do
        if f.object.published?
          li class: "action" do
            link_to "Unpublish", unpublish_admin_feat_path(f.object)
          end
        else
          li class: "action" do
            link_to "Publish", publish_admin_feat_path(f.object)
          end
        end
      end
    end
  end

  batch_action :publish do |ids|
    batch_action_collection.find(ids).each do |feat|
      feat.publish!
    end
    redirect_to collection_path, notice: "The feats have been published."
  end

  batch_action :unpublish do |ids|
    batch_action_collection.find(ids).each do |feat|
      feat.unpublish!
    end
    redirect_to collection_path, notice: "The feats have been unpublished."
  end

  batch_action :assign_source, form: -> { {source_id: Source.ordered.map { |source| [[source.icon, source.title].compact.join(" "), source.id] }} } do |ids, inputs|
    source = Source.find(inputs[:source_id])
    batch_action_collection.find(ids).each do |feat|
      feat.update!(source: source, updated_by: current_admin_user)
    end
    redirect_to collection_path, notice: "Source «#{source.title}» assigned to #{ids.size} feats."
  end

  batch_action :assign_type, form: -> { {feat_type_id: FeatType.ordered.pluck(:title, :id)} } do |ids, inputs|
    feat_type = FeatType.find(inputs[:feat_type_id])
    batch_action_collection.find(ids).each do |feat|
      feat.update!(feat_type: feat_type, updated_by: current_admin_user)
    end
    redirect_to collection_path, notice: "Type «#{feat_type.title}» assigned to #{ids.size} feats."
  end

  batch_action :assign_group, form: -> { {feat_group_id: [["— без группы —", ""]] + FeatGroup.ordered.pluck(:title, :id)} } do |ids, inputs|
    feat_group = FeatGroup.find_by(id: inputs[:feat_group_id].presence)
    batch_action_collection.find(ids).each do |feat|
      feat.update!(feat_group: feat_group, updated_by: current_admin_user)
    end
    redirect_to collection_path, notice: "Group «#{feat_group&.title || '—'}» assigned to #{ids.size} feats."
  end

  member_action :publish, method: :get do
    resource.publish!
    redirect_to resource_path, notice: "Published!"
  end

  member_action :unpublish, method: :get do
    resource.unpublish!
    redirect_to resource_path, notice: "Unpublished!"
  end

  controller do
    def scoped_collection
      super.includes(:source, :feat_type, :feat_group)
    end

    def create
      @resource = Feat.new

      if @resource.update(create_params)
        if params[:create_another] == "on"
          redirect_to new_admin_feat_path, notice: "Feat was successfully created. Create another one."
        else
          redirect_to admin_feat_path(@resource), notice: "Feat was successfully created."
        end
      else
        flash.now[:alert] = "Errors happened: " + @resource.errors.full_messages.to_sentence
        render(:new, status: :unprocessable_entity)
      end
    end

    def update
      if resource.update(update_params)
        redirect_to admin_feat_path(resource), notice: "Feat was successfully updated."
      else
        flash.now[:alert] = "Errors happened: " + resource.errors.full_messages.to_sentence
        render(:edit, status: :unprocessable_entity)
      end
    end

    def destroy
      if resource.destroy
        redirect_to collection_path, notice: "The creature has been deleted."
      else
        redirect_to collection_path, alert: "Errors happened: " + resource.errors.full_messages.to_sentence
      end
    end

    private

    def create_params
      attrs = permitted_params[:feat].to_h
      attrs[:created_by] = current_admin_user
      attrs
    end

    def update_params
      attrs = permitted_params[:feat].to_h
      attrs[:updated_by] = current_admin_user
      attrs
    end
  end

  permit_params :title,
    :original_title,
    :description,
    :category,
    :feat_type_id,
    :source_id,
    :feat_group_id,
    :min_level,
    requirement_kinds: [],
    mentions_attributes: [:id, :another_mentionable_type, :another_mentionable_id, :_destroy],
    segment_items_attributes: [:id, :attribute_resource_type, :attribute_resource_id, :_destroy]
end
