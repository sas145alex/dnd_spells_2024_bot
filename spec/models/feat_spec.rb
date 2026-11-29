require "rails_helper"

RSpec.describe Feat do
  it_behaves_like "publishable", :feat
  it_behaves_like "multisearchable", :feat
  it_behaves_like "mentionable", :feat
  it_behaves_like "segmentable", :feat
  it_behaves_like "who_did_itable", :feat

  describe "validations" do
    subject(:record) do
      build(:feat, title: title, category: category)
    end

    let(:title) { "Alert" }
    let(:category) { :general }

    it { is_expected.to be_valid }

    context "without a title" do
      let(:title) { nil }

      it { is_expected.not_to be_valid }
    end

    context "with a too-short title" do
      let(:title) { "ab" }

      it { is_expected.not_to be_valid }
    end

    context "without a category" do
      let(:category) { nil }

      it { is_expected.not_to be_valid }
    end

    context "when published with a too-short description" do
      subject(:record) do
        build(:feat, title: title, category: category, description: "x", published_at: Time.current)
      end

      it { is_expected.not_to be_valid }
    end

    context "when published without a description" do
      subject(:record) do
        build(:feat, title: title, category: category, description: "", published_at: Time.current)
      end

      it { is_expected.not_to be_valid }
    end

    context "when not published without a description" do
      subject(:record) do
        build(:feat, title: title, category: category, description: "", published_at: nil)
      end

      it { is_expected.to be_valid }
    end
  end

  describe "taxonomy" do
    subject(:record) { build(:feat, min_level: min_level, requirement_kinds: requirement_kinds) }

    let(:min_level) { nil }
    let(:requirement_kinds) { [] }

    it { is_expected.to be_valid }

    context "without a type" do
      subject(:record) { build(:feat, feat_type: nil) }

      it { is_expected.not_to be_valid }
    end

    context "with a level inside 1..20" do
      let(:min_level) { 19 }

      it { is_expected.to be_valid }
    end

    context "with a level outside 1..20" do
      let(:min_level) { 21 }

      it { is_expected.not_to be_valid }
    end

    context "with a fractional level" do
      let(:min_level) { 4.5 }

      it { is_expected.not_to be_valid }
    end

    context "with the hidden blank value the admin check boxes submit" do
      let(:requirement_kinds) { ["", "feat", "", "ability_score", "feat"] }

      it "drops blanks and duplicates and keeps the canonical order" do
        record.valid?

        expect(record.requirement_kinds).to eq(%w[ability_score feat])
      end
    end

    context "with only the hidden blank value" do
      let(:requirement_kinds) { [""] }

      it "stores an empty list" do
        record.valid?

        expect(record.requirement_kinds).to eq([])
      end
    end

    context "with an unknown requirement kind" do
      let(:requirement_kinds) { %w[feat faction] }

      it { is_expected.not_to be_valid }
    end
  end

  describe ".with_requirement_kind" do
    subject { described_class.where(id: [plain.id, caster.id, chained.id]).with_requirement_kind(kind) }

    let!(:plain) { create(:feat, requirement_kinds: []) }
    let!(:caster) { create(:feat, requirement_kinds: %w[spellcasting]) }
    let!(:chained) { create(:feat, requirement_kinds: %w[spellcasting feat]) }
    let(:kind) { "spellcasting" }

    it { is_expected.to contain_exactly(caster, chained) }

    context "with the no-requirements value" do
      let(:kind) { Feat::NO_REQUIREMENTS }

      it { is_expected.to contain_exactly(plain) }
    end
  end

  describe ".ransackable_scopes" do
    subject { described_class.ransackable_scopes }

    it { is_expected.to eq(%i[with_requirement_kind]) }
  end

  describe ".ransackable_associations" do
    subject { described_class.ransackable_associations }

    it { is_expected.to eq(%w[created_by updated_by source feat_type feat_group]) }
  end

  describe "category enum" do
    it "maps values" do
      expect(described_class.categories).to eq(
        "general" => "general",
        "origin" => "origin",
        "fighting_style" => "fighting_style",
        "epic_boon" => "epic_boon",
        "dark_gift" => "dark_gift",
        "dragonmark" => "dragonmark"
      )
    end
  end

  describe ".ordered" do
    subject { described_class.ordered }

    let!(:second) { create(:feat, category: :origin, title: "A title") }
    let!(:first) { create(:feat, category: :general, title: "Z title") }

    it "orders by category then title" do
      is_expected.to eq([first, second])
    end
  end
end
