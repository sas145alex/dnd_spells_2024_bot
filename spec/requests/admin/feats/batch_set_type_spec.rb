RSpec.describe "POST /admin/feats/batch_action (assign_type)" do
  subject(:request) do
    post batch_action_admin_feats_path, params: {
      batch_action: "assign_type",
      collection_selection: selected.map(&:id),
      batch_action_inputs: {feat_type_id: value}.to_json
    }
  end

  let(:admin) { create(:admin_user) }
  let(:target) { create(:feat_type) }
  let(:value) { target.id }
  let(:selected) { create_list(:feat, 2) }
  let!(:untouched) { create(:feat) }

  before { sign_in(admin) }

  it "assigns the type to the selected feats" do
    request

    expect(selected.map { |feat| feat.reload.feat_type }).to all(eq(target))
  end

  it "records who changed them" do
    request

    expect(selected.map { |feat| feat.reload.updated_by }).to all(eq(admin))
  end

  it "leaves the other feats alone" do
    expect { request }.not_to change { untouched.reload.feat_type_id }
  end

  it "redirects back to the list" do
    expect(request).to redirect_to(admin_feats_path)
  end
end
