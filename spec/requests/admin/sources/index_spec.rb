RSpec.describe "GET /admin/sources" do
  subject { get admin_sources_path }

  let(:admin) { create(:admin_user) }

  before do
    create(:feat, source: create(:source))
    sign_in(admin)
  end

  it { is_expected.to eq(200) }
end
