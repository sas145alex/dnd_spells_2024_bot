RSpec.describe "POST /admin/feats/batch_action (assign_source)" do
  subject(:request) do
    post batch_action_admin_feats_path, params: {
      batch_action: "assign_source",
      collection_selection: selected.map(&:id),
      batch_action_inputs: {source_id: value}.to_json
    }
  end

  let(:admin) { create(:admin_user) }
  let(:target) { create(:source) }
  let(:value) { target.id }
  let(:selected) { create_list(:feat, 2) }
  let!(:untouched) { create(:feat) }

  before { sign_in(admin) }

  it "assigns the source to the selected feats" do
    request

    expect(selected.map { |feat| feat.reload.source }).to all(eq(target))
  end

  it "records who changed them" do
    request

    expect(selected.map { |feat| feat.reload.updated_by }).to all(eq(admin))
  end

  it "leaves the other feats alone" do
    expect { request }.not_to change { untouched.reload.source_id }
  end

  it "redirects back to the list" do
    expect(request).to redirect_to(admin_feats_path)
  end
end
