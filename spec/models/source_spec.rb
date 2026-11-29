require "rails_helper"

RSpec.describe Source do
  describe "validations" do
    subject(:record) { build(:source, title: title, code: code, icon: icon) }

    let(:title) { "Эберрон" }
    let(:code) { "eberron_test" }
    let(:icon) { "🤖" }

    it { is_expected.to be_valid }

    context "without a title" do
      let(:title) { "" }

      it { is_expected.not_to be_valid }
    end

    context "with a code that is not a slug" do
      let(:code) { "Eberron 2024" }

      it { is_expected.not_to be_valid }
    end

    context "without an icon" do
      let(:icon) { "" }

      it { is_expected.to be_valid }

      it "stores nil rather than a blank string" do
        record.valid?

        expect(record.icon).to be_nil
      end
    end

    context "with an icon reserved by the feat list" do
      let(:icon) { "🔗" }

      it { is_expected.not_to be_valid }

      it "explains the reservation" do
        record.valid?

        expect(record.errors.details[:icon]).to include(a_hash_including(error: :reserved))
      end

      it "lists the reserved icons as the bot renders them" do
        record.valid?

        expect(record.errors[:icon].sole).to include(BotIcons::FEAT_LIST.join(" "))
      end
    end

    context "with a reserved icon written with U+FE0F" do
      let(:icon) { "🛡️" }

      it { is_expected.not_to be_valid }
    end

    context "with a reserved icon written without U+FE0F" do
      let(:icon) { "ℹ" }

      it { is_expected.not_to be_valid }
    end

    context "when another source already uses the icon" do
      before { create(:source, icon: "🤖") }

      it { is_expected.not_to be_valid }
    end

    context "when another source uses the same icon with a different U+FE0F spelling" do
      let(:icon) { "🧛‍♂" }

      before { create(:source, icon: "🧛‍♂️") }

      it { is_expected.not_to be_valid }
    end

    context "when updating a source that keeps its own icon" do
      subject(:record) { create(:source, icon: "🤖") }

      it { is_expected.to be_valid }
    end
  end

  describe ".ordered" do
    subject { described_class.where(id: [first.id, second.id, third.id]).ordered }

    let!(:third) { create(:source, position: 2, title: "А") }
    let!(:second) { create(:source, position: 1, title: "Б") }
    let!(:first) { create(:source, position: 1, title: "А1") }

    it { is_expected.to eq([first, second, third]) }
  end

  describe ".leading_icon" do
    subject { described_class.leading_icon(title) }

    let(:title) { "🤖 Метка бури" }

    it { is_expected.to eq("🤖") }

    context "with a ZWJ sequence" do
      let(:title) { "🧛‍♂️ Выживший" }

      it { is_expected.to eq("🧛‍♂️") }
    end

    context "with a keycap" do
      let(:title) { "3️⃣ Черта" }

      it { is_expected.to eq("3️⃣") }
    end

    context "without an icon" do
      let(:title) { "Бдительный" }

      it { is_expected.to be_nil }
    end

    context "with a blank title" do
      let(:title) { nil }

      it { is_expected.to be_nil }
    end
  end

  describe ".matching_icon" do
    subject { described_class.matching_icon(icon) }

    let!(:source) { create(:source, icon: "🧛‍♂️") }
    let(:icon) { "🧛‍♂" }

    it { is_expected.to eq(source) }

    context "with an unknown icon" do
      let(:icon) { "🦄" }

      it { is_expected.to be_nil }
    end

    context "with a blank icon" do
      let(:icon) { nil }

      it { is_expected.to be_nil }
    end
  end

  describe "#label" do
    subject { source.label }

    let(:source) { build(:source, title: "Эберрон", icon: "🤖") }

    it { is_expected.to eq("🤖 Эберрон") }

    context "without an icon" do
      let(:source) { build(:source, title: "Основные книги 2024", icon: nil) }

      it { is_expected.to eq("Основные книги 2024") }
    end
  end

  describe "#strip_icon_from" do
    subject { source.strip_icon_from(title) }

    let(:source) { build(:source, icon: "🤖") }
    let(:title) { "🤖  Метка бури" }

    it { is_expected.to eq("Метка бури") }

    context "with another icon" do
      let(:title) { "🐉 Метка бури" }

      it { is_expected.to eq("🐉 Метка бури") }
    end

    context "without an icon in the title" do
      let(:title) { "Метка бури" }

      it { is_expected.to eq("Метка бури") }
    end

    context "when the source has no icon" do
      let(:source) { build(:source, icon: nil) }

      it { is_expected.to eq("🤖  Метка бури") }
    end
  end

  describe "deleting a source in use" do
    subject(:destroy) { source.destroy }

    let(:source) { create(:source) }

    before { create(:feat, source: source) }

    it { is_expected.to be(false) }
  end
end
