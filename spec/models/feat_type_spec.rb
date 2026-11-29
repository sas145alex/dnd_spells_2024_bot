require "rails_helper"

RSpec.describe FeatType do
  describe "validations" do
    subject(:record) { build(:feat_type, title: title) }

    let(:title) { "Заголовок" }

    it { is_expected.to be_valid }

    context "without a title" do
      let(:title) { " " }

      it { is_expected.not_to be_valid }
    end

    context "with a taken title" do
      before { create(:feat_type, title: "Заголовок") }

      it { is_expected.not_to be_valid }
    end
  end

  describe ".ordered" do
    subject { described_class.where(id: [first.id, second.id, third.id]).ordered }

    let!(:third) { create(:feat_type, position: 2, title: "А") }
    let!(:second) { create(:feat_type, position: 1, title: "Б") }
    let!(:first) { create(:feat_type, position: 1, title: "А1") }

    it { is_expected.to eq([first, second, third]) }
  end

  describe "deleting a record in use" do
    subject(:destroy) { record.destroy }

    let(:record) { create(:feat_type) }

    before { create(:feat, feat_type: record) }

    it { is_expected.to be(false) }
  end
end
