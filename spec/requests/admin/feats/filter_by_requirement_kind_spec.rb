RSpec.describe "GET /admin/feats with taxonomy filters" do
  subject(:request) { get admin_feats_path, params: {q: query} }

  let(:admin) { create(:admin_user) }
  let(:query) { {with_requirement_kind: "spellcasting"} }

  before do
    create(:feat, title: "Черта заклинателя", requirement_kinds: %w[spellcasting], source: create(:source))
    create(:feat, title: "Черта без требований", requirement_kinds: [])
    sign_in(admin)
  end

  it "keeps feats with the requirement kind" do
    request

    expect(response.body).to include("Черта заклинателя")
    expect(response.body).not_to include("Черта без требований")
  end

  context "with the no-requirements value" do
    let(:query) { {with_requirement_kind: Feat::NO_REQUIREMENTS} }

    it "keeps feats without requirements" do
      request

      expect(response.body).to include("Черта без требований")
      expect(response.body).not_to include("Черта заклинателя")
    end
  end

  context "with the without-source filter" do
    let(:query) { {source_id_null: "true"} }

    it "keeps feats that have no source yet" do
      request

      expect(response.body).to include("Черта без требований")
      expect(response.body).not_to include("Черта заклинателя")
    end
  end
end
