RSpec.describe "GET /admin/feats" do
  subject(:request) { get admin_feats_path }

  let(:admin) { create(:admin_user) }

  before do
    create(:feat)
    create(
      :feat,
      title: "Старшая метка бури",
      source: create(:source, :with_icon, title: "Эберрон"),
      feat_group: create(:feat_group, title: "Драконьи метки"),
      min_level: 4,
      requirement_kinds: %w[feat setting]
    )
    sign_in(admin)
  end

  it { is_expected.to eq(200) }

  it "shows the taxonomy columns" do
    request

    expect(response.body).to include("Эберрон", "Драконьи метки", "🔗")
  end
end
