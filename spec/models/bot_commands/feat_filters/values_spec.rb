require "rails_helper"

RSpec.describe BotCommands::FeatFilters::Values do
  subject { described_class.call(dimension) }

  let(:dimension) { "source" }
  let!(:used) { create(:source, title: "Эберрон", icon: "🤖", position: 2) }
  let!(:core) { create(:source, title: "Основные книги 2024", position: 1) }
  let!(:unused) { create(:source, title: "Лорвин", icon: "🧚", position: 3) }

  before do
    create(:feat, source: used, published_at: Time.current, min_level: 8)
    create(:feat, source: core, published_at: Time.current)
    create(:feat, source: unused, published_at: nil, min_level: 12)
  end

  it "lists the sources of published feats in their order" do
    is_expected.to eq([[core.id.to_s, "Основные книги 2024"], [used.id.to_s, "🤖 Эберрон"]])
  end

  context "when labelling a selection" do
    subject { described_class.call(dimension, only: [unused.id]) }

    it { is_expected.to eq([[unused.id.to_s, "🧚 Лорвин"]]) }
  end

  context "for the level" do
    let(:dimension) { "level" }

    it { is_expected.to eq([["1", "1-й уровень"], ["8", "8-й уровень"]]) }
  end

  context "for the requirements" do
    let(:dimension) { "req" }

    it do
      is_expected.to eq([
        ["none", "Без особых требований"],
        ["ability_score", "🔢 Высокое значение характеристики"],
        ["spellcasting", "🪄 Заклинатель"],
        ["martial", "Боевые умения"],
        ["proficiency", "🛡️ Владение снаряжением"],
        ["species", "🧬 Вид"],
        ["feat", "🔗 Другая черта"],
        ["setting", "Сеттинг кампании"]
      ])
    end
  end

  context "for the raised ability" do
    let(:dimension) { "ability" }

    it "lists the six abilities in the canonical order" do
      expect(subject.map(&:last).first(6)).to eq(%w[Сила Ловкость Телосложение Интеллект Мудрость Харизма])
    end
  end

  context "for the type" do
    let(:dimension) { "type" }

    it { is_expected.to match_array(Feat.published.map { |feat| [feat.feat_type_id.to_s, feat.feat_type.title] }) }
  end

  context "for the group" do
    let(:dimension) { "group" }

    it { is_expected.to eq([]) }
  end

  context "for an unknown dimension" do
    let(:dimension) { "faction" }

    it { is_expected.to eq([]) }
  end
end
