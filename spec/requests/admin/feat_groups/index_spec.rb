RSpec.describe "GET /admin/feat_groups" do
  subject { get admin_feat_groups_path }

  let(:admin) { create(:admin_user) }

  before do
    create(:feat, feat_group: create(:feat_group))
    sign_in(admin)
  end

  it { is_expected.to eq(200) }
end
