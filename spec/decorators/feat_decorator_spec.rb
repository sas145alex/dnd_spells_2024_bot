require "rails_helper"

RSpec.describe FeatDecorator do
  let(:eberron) { build(:source, title: "Эберрон", icon: "🤖") }
  let(:core) { build(:source, title: "Основные книги 2024", icon: nil) }

  describe "#source_icon" do
    subject { feat.decorate.source_icon }

    let(:feat) { build(:feat, source: source) }
    let(:source) { eberron }

    it { is_expected.to eq("🤖") }

    context "with a source without an icon" do
      let(:source) { core }

      it { is_expected.to be_nil }
    end

    context "without a source" do
      let(:source) { nil }

      it { is_expected.to be_nil }
    end
  end

  describe "#plain_title" do
    subject { feat.decorate.plain_title }

    let(:feat) { build(:feat, title: title, source: eberron) }
    let(:title) { "Метка бури" }

    it { is_expected.to eq("Метка бури") }

    context "when the title still carries the source icon" do
      let(:title) { "🤖 Метка бури" }

      it { is_expected.to eq("Метка бури") }
    end

    context "without a source" do
      let(:feat) { build(:feat, title: "🤖 Метка бури", source: nil) }

      it { is_expected.to eq("🤖 Метка бури") }
    end
  end

  describe "#title" do
    subject(:title) { feat.decorate.title }

    let(:feat) { build(:feat, title: feat_title, original_title: original_title, source: source) }
    let(:feat_title) { "Меткий стрелок" }
    let(:original_title) { "Sharpshooter" }
    let(:source) { nil }

    it { is_expected.to eq("Меткий стрелок [Sharpshooter]") }

    context "without an original title" do
      let(:original_title) { nil }

      it { is_expected.to eq("Меткий стрелок") }
    end

    context "with a source icon" do
      let(:source) { eberron }
      let(:original_title) { nil }

      it { is_expected.to eq("🤖 Меткий стрелок") }
    end

    context "when the title still carries the source icon" do
      let(:source) { eberron }
      let(:feat_title) { "🤖 Меткий стрелок" }
      let(:original_title) { nil }

      it "shows the icon once" do
        expect(title).to eq("🤖 Меткий стрелок")
      end
    end
  end

  describe "#list_title" do
    subject { feat.decorate.list_title }

    let(:feat) do
      build(:feat, title: "Старшая метка бури", original_title: "Greater Mark of Storm", source: source, min_level: min_level, requirement_kinds: requirement_kinds)
    end
    let(:source) { eberron }
    let(:min_level) { 4 }
    let(:requirement_kinds) { %w[feat setting] }

    it { is_expected.to eq("[4] 🤖 Старшая метка бури 🔗") }

    context "without a level requirement" do
      let(:min_level) { nil }

      it { is_expected.to eq("🤖 Старшая метка бури 🔗") }
    end

    context "with a source without an icon" do
      let(:source) { core }

      it { is_expected.to eq("[4] Старшая метка бури 🔗") }
    end

    context "with every requirement kind" do
      let(:requirement_kinds) { Feat::REQUIREMENT_KINDS.reverse }

      it "keeps the icons in the fixed order" do
        is_expected.to eq("[4] 🤖 Старшая метка бури 🔢 🪄 🛡️ 🧬 🔗")
      end
    end

    context "without requirements" do
      let(:requirement_kinds) { [] }
      let(:min_level) { nil }
      let(:source) { nil }

      it { is_expected.to eq("Старшая метка бури") }
    end
  end

  describe "#requirement_icons" do
    subject { feat.decorate.requirement_icons }

    let(:feat) { build(:feat, requirement_kinds: requirement_kinds) }
    let(:requirement_kinds) { %w[ability_score spellcasting martial proficiency species feat setting] }

    it { is_expected.to eq(%w[🔢 🪄 🛡️ 🧬 🔗]) }

    context "without requirements" do
      let(:requirement_kinds) { [] }

      it { is_expected.to eq([]) }
    end

    context "with kinds that have no icon" do
      let(:requirement_kinds) { %w[martial setting] }

      it { is_expected.to eq([]) }
    end
  end

  describe "#global_search_title" do
    subject { feat.decorate.global_search_title }

    let(:feat) { build(:feat, title: "старшая метка бури", original_title: "Greater Mark of Storm", source: source) }
    let(:source) { eberron }

    it "puts the icon after the capitalized title's prefix" do
      is_expected.to eq("[#{Feat.model_name.human}] 🤖 Старшая метка бури")
    end

    context "without a source icon" do
      let(:source) { core }

      it { is_expected.to eq("[#{Feat.model_name.human}] Старшая метка бури") }
    end
  end

  describe "#card_header" do
    subject { feat.decorate.card_header }

    let(:feat) { build(:feat, feat_type: build(:feat_type, title: "Общая черта"), source: source, feat_group: feat_group) }
    let(:source) { eberron }
    let(:feat_group) { build(:feat_group, title: "Драконьи метки") }

    it { is_expected.to eq("Общая черта · Эберрон · Драконьи метки") }

    context "without a source and a group" do
      let(:source) { nil }
      let(:feat_group) { nil }

      it { is_expected.to eq("Общая черта") }
    end
  end

  describe "#description_for_telegram" do
    subject(:description) { feat.decorate.description_for_telegram }

    let(:feat) do
      build(
        :feat,
        title: "Старшая метка <бури>",
        description: raw_description,
        feat_type: build(:feat_type, title: "Общая черта"),
        source: eberron,
        feat_group: feat_group
      )
    end
    let(:raw_description) { "**Hello**" }
    let(:feat_group) { nil }

    it "puts the title and the header above the description" do
      is_expected.to eq(<<~HTML.chomp)
        <b>🤖 Старшая метка &lt;бури&gt;</b>
        <i>Общая черта · Эберрон</i>

        #{FormatChanger.markdown_to_telegram_markdown(raw_description).strip}
      HTML
    end

    context "when the description is blank" do
      let(:raw_description) { "" }

      it { is_expected.to be_nil }
    end
  end

  describe "#parse_mode_for_telegram" do
    subject(:parse_mode) { feat.decorate.parse_mode_for_telegram }

    let(:feat) { build(:feat) }

    it { is_expected.to eq("HTML") }
  end
end
