require "rails_helper"

RSpec.describe Characteristic do
  it_behaves_like "publishable", :characteristic
  it_behaves_like "mentionable", :characteristic
  it_behaves_like "segmentable", :characteristic
  it_behaves_like "who_did_itable", :characteristic

  describe "validations" do
    subject(:record) do
      build(:characteristic, title: title, description: description, published_at: published_at)
    end

    let(:title) { "Strength" }
    let(:description) { "A valid description." }
    let(:published_at) { nil }

    it { is_expected.to be_valid }

    context "without a title" do
      let(:title) { nil }

      it { is_expected.not_to be_valid }
    end

    context "with a too-short title" do
      let(:title) { "ab" }

      it { is_expected.not_to be_valid }
    end

    context "when published without a description" do
      let(:published_at) { Time.current }
      let(:description) { nil }

      it { is_expected.not_to be_valid }
    end

    context "when unpublished without a description" do
      let(:description) { nil }

      it { is_expected.to be_valid }
    end
  end

  describe ".ordered" do
    subject { described_class.ordered.where(id: [first.id, second.id]) }

    let!(:second) { create(:characteristic, title: "B title") }
    let!(:first) { create(:characteristic, title: "A title") }

    it { is_expected.to eq([first, second]) }

    context "with the six abilities" do
      subject { described_class.ordered.where(id: abilities.map(&:id)).map(&:original_title) }

      let!(:abilities) do
        %w[Charisma Wisdom Intelligence Constitution Dexterity Strength].map do |original_title|
          create(:characteristic, original_title: original_title)
        end
      end

      it { is_expected.to eq(%w[Strength Dexterity Constitution Intelligence Wisdom Charisma]) }
    end

    context "with an ability and a characteristic outside the canonical list" do
      subject { described_class.ordered.where(id: [other.id, strength.id]) }

      let!(:other) { create(:characteristic, title: "Ааа", original_title: "Luck") }
      let!(:strength) { create(:characteristic, title: "Яяя", original_title: "Strength") }

      it { is_expected.to eq([strength, other]) }
    end
  end
end
