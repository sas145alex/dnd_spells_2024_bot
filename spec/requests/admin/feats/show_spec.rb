RSpec.describe "GET /admin/feats/:id" do
  subject(:request) { get admin_feat_path(feat) }

  let(:admin) { create(:admin_user) }
  let(:feat) { create(:feat, source: create(:source, title: "Эберрон"), min_level: 4, requirement_kinds: %w[species feat]) }

  before { sign_in(admin) }

  it { is_expected.to eq(200) }

  it "shows the requirement kinds by name" do
    request

    expect(response.body).to include("Эберрон", "Вид, Другая черта")
  end
end
