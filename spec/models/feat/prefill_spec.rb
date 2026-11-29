require "rails_helper"

RSpec.describe Feat::Prefill do
  subject(:result) { described_class.call(apply: apply, overwrite: overwrite, updated_by: admin) }

  let(:apply) { false }
  let(:overwrite) { false }
  let(:admin) { create(:admin_user) }

  # `category` is ignored by the model but still read by the prefill from the column.
  def create_feat(legacy_category: nil, **attributes)
    create(:feat, **attributes).tap do |feat|
      Feat.where(id: feat.id).update_all(category: legacy_category) if legacy_category
    end
  end

  let!(:core) { create(:source, code: Source::CORE_CODE, title: "Основные книги 2024") }
  let!(:eberron) { create(:source, code: "eberron", title: "Эберрон", icon: "🤖") }
  let!(:ravenloft) { create(:source, code: "ravenloft", title: "Равенлофт", icon: "🧛‍♂️") }
  let!(:general_type) { create(:feat_type, title: "Общая черта") }
  let!(:dragonmark_type) { create(:feat_type, title: "Черта драконьей метки") }
  let!(:origin_type) { create(:feat_type, title: "Черта происхождения") }
  let!(:epic_type) { create(:feat_type, title: "Эпический дар") }

  let!(:greater_mark) do
    create_feat(
      title: "🤖 Старшая метка бури",
      legacy_category: "dragonmark",
      feat_type: dragonmark_type,
      description: "*Универсальная черта (Требования: кампания в Эберроне, 4 уровень, черта Метка бури)*\r\nТекст."
    )
  end
  let!(:alert) { create_feat(title: "Бдительный", legacy_category: "origin", feat_type: origin_type, description: "Вы получаете следующие эффекты:") }
  let!(:survivor) { create_feat(title: "🧛‍♂ Выживший", legacy_category: "origin", feat_type: origin_type, description: "*Черта происхождения*") }

  describe "a dry run" do
    it "writes nothing" do
      expect { result }.not_to change { greater_mark.reload.attributes }
    end

    it "lists every feat that would change" do
      expect(result.changes.map(&:feat)).to contain_exactly(greater_mark, alert, survivor)
    end

    it "describes the change of each attribute" do
      change = result.changes.detect { |item| item.feat == greater_mark }

      expect(change.after).to eq(
        "source_id" => "eberron",
        "feat_type_id" => "Общая черта",
        "min_level" => 4,
        "requirement_kinds" => %w[feat setting]
      )
    end

    it "reports the totals the feats would have" do
      expect(result.totals).to include(
        count: 3,
        levels: [[nil, 2], [4, 1]],
        types: contain_exactly(["Общая черта", 1], ["Черта происхождения", 2]),
        sources: contain_exactly(["core2024", 1], ["eberron", 1], ["ravenloft", 1])
      )
    end

    it "prints a dry-run report" do
      expect(result.report).to start_with("ПРОБНЫЙ ПРОГОН: изменится черт — 3")
    end
  end

  describe "an applied run" do
    let(:apply) { true }

    it "fills the structured columns" do
      result

      expect(greater_mark.reload).to have_attributes(
        source: eberron,
        feat_type: general_type,
        min_level: 4,
        requirement_kinds: %w[feat setting],
        updated_by: admin
      )
    end

    it "gives a feat without an icon the core source" do
      result

      expect(alert.reload.source).to eq(core)
    end

    it "matches an icon regardless of U+FE0F" do
      result

      expect(survivor.reload.source).to eq(ravenloft)
    end

    it "prints an applied report" do
      expect(result.report).to start_with("ЗАПИСАНО: обновлено черт — 3")
    end

    it "is idempotent" do
      described_class.call(apply: true, updated_by: admin)

      expect(result.changes).to be_empty
    end
  end

  context "when a content manager already corrected the feat" do
    let(:apply) { true }

    before do
      greater_mark.update!(feat_type: epic_type, min_level: 8, requirement_kinds: %w[feat], source: ravenloft)
    end

    it "keeps the manual markup" do
      result

      expect(greater_mark.reload).to have_attributes(
        source: ravenloft,
        feat_type: epic_type,
        min_level: 8,
        requirement_kinds: %w[feat]
      )
    end

    context "with overwrite" do
      let(:overwrite) { true }

      it "recomputes every field" do
        result

        expect(greater_mark.reload).to have_attributes(
          source: eberron,
          feat_type: general_type,
          min_level: 4,
          requirement_kinds: %w[feat setting]
        )
      end
    end
  end

  describe "anomalies" do
    subject(:anomalies) { result.anomalies }

    let!(:path_type) { create(:feat_type, title: "Черта пути") }
    let!(:path_feat) do
      create_feat(title: "Власть ужаса", legacy_category: "general", feat_type: general_type, description: "*Черта пути рыцаря смерти*\r\n*Требование: черта «Посвящённый рыцаря смерти»*")
    end
    let!(:tormentor) { create_feat(title: "Фейский мучитель", legacy_category: "origin", feat_type: origin_type, description: "Текст.") }
    let!(:boon) { create_feat(title: "Дар глаза охотника", legacy_category: "epic_boon", feat_type: epic_type, description: "*Эпический дар (требуется 19-й уровень или выше)*") }
    let!(:boon_with_segment) { create_feat(title: "Дар удачи", legacy_category: "epic_boon", feat_type: epic_type, description: "*Эпический дар (требуется 19-й уровень или выше)*") }
    let!(:stray_icon) { create_feat(title: "🦄 Единорог", legacy_category: "general", feat_type: general_type, description: "*Черта фракции (требование: членство в Жентариме)*") }

    before do
      create(:segment, resource: tormentor, attribute_resource: create(:characteristic))
      create(:segment, resource: boon_with_segment, attribute_resource: create(:characteristic))
    end

    it "flags a feat requirement without a level" do
      expect(anomalies["Требует черту, но без требования уровня"]).to eq(["##{path_feat.id} Власть ужаса"])
    end

    it "flags an origin feat that raises an ability" do
      expect(anomalies["Черта происхождения повышает характеристику (проверить тип и уровень)"]).to eq(["##{tormentor.id} Фейский мучитель"])
    end

    it "flags an epic boon without an ability segment" do
      expect(anomalies["Эпический дар без сегмента характеристики (добавить сегменты)"]).to eq(["##{boon.id} Дар глаза охотника"])
    end

    it "flags an unknown icon and unrecognized header text" do
      expect(anomalies["Неизвестный значок или нераспознанный текст шапки"]).to eq([
        "##{stray_icon.id} 🦄 Единорог: неизвестный значок 🦄",
        "##{stray_icon.id} 🦄 Единорог: черта фракции | членство в жентариме"
      ])
    end

    context "when the header names a type that does not exist" do
      before { path_type.destroy! }

      it "flags the missing type and keeps the current one" do
        expect(anomalies["Неизвестный значок или нераспознанный текст шапки"]).to include("##{path_feat.id} Власть ужаса: нет типа «Черта пути»")
        expect(path_feat.reload.feat_type).to eq(general_type)
      end
    end

    it "prints every group in the report" do
      expect(result.report).to include("Аномалии — проверить в админке:", "  Требует черту, но без требования уровня: 1")
    end
  end
end
