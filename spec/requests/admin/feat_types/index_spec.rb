RSpec.describe "GET /admin/feat_types" do
  subject { get admin_feat_types_path }

  let(:admin) { create(:admin_user) }

  before do
    create(:feat, feat_type: create(:feat_type))
    sign_in(admin)
  end

  it { is_expected.to eq(200) }
end
