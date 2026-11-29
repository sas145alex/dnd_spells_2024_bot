RSpec.describe "GET /admin/feats/:id/edit" do
  subject(:request) { get edit_admin_feat_path(feat) }

  let(:admin) { create(:admin_user) }
  let(:feat) { create(:feat, requirement_kinds: %w[species]) }

  before do
    create(:source, title: "Эберрон")
    create(:feat_group, title: "Драконьи метки")
    sign_in(admin)
  end

  it { is_expected.to eq(200) }

  it "renders the taxonomy inputs" do
    request

    expect(response.body).to include("Эберрон", "Драконьи метки", Feat.human_enum_names(:requirement, :species), 'name="feat[requirement_kinds][]"')
  end
end
