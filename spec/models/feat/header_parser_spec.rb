require "rails_helper"

RSpec.describe Feat::HeaderParser do
  subject(:parsed) { described_class.call(description) }

  let(:description) { "*Общая черта (требование: уровень 4+, эльф)*\r\n\r\nВы получаете следующие эффекты:" }

  it do
    is_expected.to eq(
      type_title: "Общая черта",
      min_level: 4,
      requirement_kinds: %w[species],
      unclassified: []
    )
  end

  # Header formats taken from the production feats (dump of 2026-11-29).
  {
    "*Черта происхождения*" =>
      ["Черта происхождения", nil, []],
    "*Требования: уровень 19+*" =>
      [nil, 19, []],
    "*Необходимые условия: Уровень 4+*" =>
      [nil, 4, []],
    "*Необходимое условие: Уровень 4+*" =>
      [nil, 4, []],
    "*Требование: 19-й уровень и выше*" =>
      [nil, 19, []],
    "*Эпический дар (требуется 19-й уровень или выше)*" =>
      ["Эпический дар", 19, []],
    "*Черта эпического дара (требование: уровень 19+, умение «Использование заклинаний» или «Магия договора»)*" =>
      ["Эпический дар", 19, %w[spellcasting]],
    "*Черта Эпического дара (Требования: кампания в Эберроне, 19 уровень)*" =>
      ["Эпический дар", 19, %w[setting]],
    "*Требование: 4 уровень+, черта «Инфернальный договор»*" =>
      [nil, 4, %w[feat]],
    "*Общая черта (требование: 4+ уровень, умение «Использование заклинаний» или «Магия договора»)*" =>
      ["Общая черта", 4, %w[spellcasting]],
    "*Требование: 12-й уровень, как минимум две черты пути лича*" =>
      [nil, 12, %w[feat]],
    "*Черта Тёмного дара (Требования: кампания в Равенлофте)*" =>
      ["Тёмный дар", nil, %w[setting]],
    "*Черты Боевого стиля (Требования: умение Боевой стиль)*" =>
      ["Черта боевого стиля", nil, %w[martial]],
    "*Требование: Умение Боевой стиль*" =>
      [nil, nil, %w[martial]],
    "*Требования: уровень 4+, умение Оружейные приемы*" =>
      [nil, 4, %w[martial]],
    "*Требование: 4-й уровень, умение «Оружейные приёмы»*" =>
      [nil, 4, %w[martial]],
    "*Необходимые условия: Уровень 4+, Интеллект13+*" =>
      [nil, 4, %w[ability_score]],
    "*Необходимые условия: Уровень 4+, Интеллект, Мудрость или Харизма 13+*" =>
      [nil, 4, %w[ability_score]],
    "*Необходимые условия: Уровень 4+, Сила или Ловкость 13+*" =>
      [nil, 4, %w[ability_score]],
    "*Необходимые условия: Уровень 4+, владение средними доспехами*" =>
      [nil, 4, %w[proficiency]],
    "*Необходимые условия: Уровень 4+, умение Использоваие заклинаний или Магия договора*" =>
      [nil, 4, %w[spellcasting]],
    "*Необходимые условия: Уровень 4+, способность Использование заклинаний или Магия договора*" =>
      [nil, 4, %w[spellcasting]],
    "*Требования: уровень 4+, черта «Новобранец Пурпурного Дракона» или владение воинским оружием*" =>
      [nil, 4, %w[proficiency feat]],
    "Требования: уровень 4+, черта «Искра чаропламени» или умение «Сотворение заклинаний», или «Магия договора»*" =>
      [nil, 4, %w[spellcasting feat]],
    "*Требования: уровень 4+, черта Теневой договор*" =>
      [nil, 4, %w[feat]],
    "Требования: уровень 4+*" =>
      [nil, 4, []],
    "Черта происхождения (требование: ченжлинг)" =>
      ["Черта происхождения", nil, %w[species]],
    "Черта происхождения (требование: дхакаанский гхаал’дар хобгоблин, голин’дар гоблин или гуул’дар багбер)" =>
      ["Черта происхождения", nil, %w[species]],
    "*Общая черта (требование: 4 уровень+, шифтер)*" =>
      ["Общая черта", 4, %w[species]],
    "*Универсальная черта (Требования: кампания в Эберроне, 4 уровень, черта Метка тени)*" =>
      ["Общая черта", 4, %w[feat setting]],
    "*Универсальная черта (Требования: кампания в Эберроне, 4 уровень, любая черта Драконьей метки)*" =>
      ["Общая черта", 4, %w[feat setting]],
    "*Черта Пути цереморфоза (требование: уровень 12+, как минимум две черты Пути цереморфоза)*" =>
      ["Черта пути", 12, %w[feat]],
    "*Черта Пути цереморфоза (требование: черта Носитель головастика)*" =>
      ["Черта пути", nil, %w[feat]]
  }.each do |header, (type_title, min_level, requirement_kinds)|
    context "with the header #{header}" do
      let(:description) { "#{header}\r\n\r\nВы получаете следующие эффекты:" }

      it do
        is_expected.to eq(
          type_title: type_title,
          min_level: min_level,
          requirement_kinds: requirement_kinds,
          unclassified: []
        )
      end
    end
  end

  describe "prohibitions are not requirements" do
    {
      "*Черта Драконьей метки (Требования: кампания в Эберроне, не можете иметь другую черту Драконьей метки)*" =>
        ["Черта драконьей метки", %w[setting]],
      "*Черты Планарного договора (Требования: нельзя иметь другую черту Планарного договора)*" =>
        ["Черта планарного договора", []],
      "*Черта планарного договора (требование: отсутствие другой черты планарного договора)*" =>
        ["Черта планарного договора", []],
      "*Черта Планарного договора*\r\n*Требование: у вас не должно быть другой черты Планарного договора*" =>
        ["Черта планарного договора", []]
    }.each do |header, (type_title, requirement_kinds)|
      context "with the header #{header}" do
        let(:description) { "#{header}\r\n\r\nТекст." }

        it do
          is_expected.to eq(type_title: type_title, min_level: nil, requirement_kinds: requirement_kinds, unclassified: [])
        end
      end
    end
  end

  context "with a two-line path header" do
    let(:description) do
      "*Черта пути рыцаря смерти*\r\n*Требование: 8-й уровень, черта «Посвящённый рыцаря смерти»*\r\n\r\nВы получаете:"
    end

    it { is_expected.to eq(type_title: "Черта пути", min_level: 8, requirement_kinds: %w[feat], unclassified: []) }
  end

  context "with a header split by blank lines" do
    let(:description) { "\r\n*Черта пути лича*\r\n\r\n*Требование: черта «Посвящённый лич»*\r\n\r\nТекст." }

    it { is_expected.to eq(type_title: "Черта пути", min_level: nil, requirement_kinds: %w[feat], unclassified: []) }
  end

  context "without a header" do
    let(:description) { "Вы получаете следующие эффекты:\r\n**Владение инструментами.** Вы получаете владение тремя инструментами." }

    it { is_expected.to eq(type_title: nil, min_level: nil, requirement_kinds: [], unclassified: []) }
  end

  context "with requirements mentioned only in the body" do
    let(:description) do
      "*Черта происхождения*\r\n**Два заговора.** Выберите Интеллект, Мудрость или Харизма 13+ и черту «Посвящённый в магию»."
    end

    it { is_expected.to eq(type_title: "Черта происхождения", min_level: nil, requirement_kinds: [], unclassified: []) }
  end

  context "with a bold first line" do
    let(:description) { "**Владение доспехами.** Вы получаете владение лёгкими доспехами." }

    it { is_expected.to eq(type_title: nil, min_level: nil, requirement_kinds: [], unclassified: []) }
  end

  context "with an unknown label and an unknown requirement" do
    let(:description) { "*Черта фракции (требование: членство в Жентариме)*" }

    it do
      is_expected.to eq(
        type_title: nil,
        min_level: nil,
        requirement_kinds: [],
        unclassified: ["черта фракции", "членство в жентариме"]
      )
    end
  end

  context "with a blank description" do
    let(:description) { nil }

    it { is_expected.to eq(type_title: nil, min_level: nil, requirement_kinds: [], unclassified: []) }
  end
end
