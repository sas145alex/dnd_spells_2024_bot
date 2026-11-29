require "rails_helper"

RSpec.describe BotCommands::FeatFilters::ApplyFilters do
  subject(:feats) { described_class.call(scope: Feat.where(id: all_feats.map(&:id)), filters: filters) }

  let(:filters) { {} }
  let(:eberron) { create(:source) }
  let(:ravenloft) { create(:source) }
  let(:general) { create(:feat_type) }
  let(:marks) { create(:feat_group) }
  let(:strength) { create(:characteristic) }
  let(:dexterity) { create(:characteristic) }

  let!(:storm_mark) { create(:feat, source: eberron, feat_type: general, feat_group: marks, min_level: 4, requirement_kinds: %w[feat setting]) }
  let!(:survivor) { create(:feat, source: ravenloft, min_level: nil, requirement_kinds: []) }
  let!(:caster) { create(:feat, source: eberron, feat_type: general, min_level: 19, requirement_kinds: %w[spellcasting]) }
  let(:all_feats) { [storm_mark, survivor, caster] }

  it { is_expected.to contain_exactly(storm_mark, survivor, caster) }

  context "with several values of one filter" do
    let(:filters) { {"source" => [eberron.id.to_s, ravenloft.id.to_s]} }

    it "ORs them" do
      is_expected.to contain_exactly(storm_mark, survivor, caster)
    end
  end

  context "with two filters" do
    let(:filters) { {"source" => [eberron.id.to_s], "req" => %w[spellcasting]} }

    it "ANDs them" do
      is_expected.to contain_exactly(caster)
    end
  end

  context "by type and group" do
    let(:filters) { {"type" => [general.id.to_s], "group" => [marks.id.to_s]} }

    it { is_expected.to contain_exactly(storm_mark) }
  end

  context "by requirements" do
    let(:filters) { {"req" => %w[feat]} }

    it { is_expected.to contain_exactly(storm_mark) }

    context "with no requirements" do
      let(:filters) { {"req" => %w[none]} }

      it { is_expected.to contain_exactly(survivor) }
    end

    context "with no requirements or a specific kind" do
      let(:filters) { {"req" => %w[none spellcasting]} }

      it { is_expected.to contain_exactly(survivor, caster) }
    end

    context "together with another filter" do
      let(:filters) { {"req" => %w[none spellcasting], "source" => [ravenloft.id.to_s]} }

      it "keeps the OR inside its parentheses" do
        is_expected.to contain_exactly(survivor)
      end
    end
  end

  context "by level" do
    let(:filters) { {"level" => ["4"]} }

    it "keeps feats available at that level, including those without a level requirement" do
      is_expected.to contain_exactly(storm_mark, survivor)
    end

    context "at level 1" do
      let(:filters) { {"level" => ["1"]} }

      it { is_expected.to contain_exactly(survivor) }
    end
  end

  context "by raised ability" do
    let(:filters) { {"ability" => [strength.id.to_s, dexterity.id.to_s]} }

    before do
      create(:segment, resource: storm_mark, attribute_resource: strength)
      create(:segment, resource: storm_mark, attribute_resource: dexterity)
      create(:segment, resource: caster, attribute_resource: dexterity)
      create(:segment, resource: survivor, attribute_resource: create(:spell))
    end

    it { is_expected.to contain_exactly(storm_mark, caster) }

    it "counts a feat raising two of the abilities once" do
      expect(feats.count).to eq(2)
    end
  end

  context "with an unknown dimension" do
    let(:filters) { {"faction" => ["1"]} }

    it { is_expected.to contain_exactly(storm_mark, survivor, caster) }
  end
end
