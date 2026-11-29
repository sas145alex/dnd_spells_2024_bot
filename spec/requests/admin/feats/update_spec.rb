RSpec.describe "PATCH /admin/feats/:id" do
  subject(:request) { patch admin_feat_path(feat), params: {feat: feat_params} }

  let(:admin) { create(:admin_user) }
  let(:feat) { create(:feat, requirement_kinds: %w[feat setting]) }
  let(:source) { create(:source) }
  let(:feat_group) { create(:feat_group) }
  let(:feat_params) do
    {
      source_id: source.id,
      feat_group_id: feat_group.id,
      min_level: "8",
      requirement_kinds: ["", "spellcasting", "feat"]
    }
  end

  before { sign_in(admin) }

  it "stores the taxonomy without the hidden blank value" do
    request

    expect(feat.reload).to have_attributes(
      source: source,
      feat_group: feat_group,
      min_level: 8,
      requirement_kinds: %w[spellcasting feat],
      updated_by: admin
    )
  end

  context "when every requirement box is unticked" do
    let(:feat_params) { {requirement_kinds: [""]} }

    it "clears the requirement kinds" do
      expect { request }.to change { feat.reload.requirement_kinds }.to([])
    end
  end
end
