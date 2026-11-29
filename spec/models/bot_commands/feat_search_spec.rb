require "rails_helper"

RSpec.describe BotCommands::FeatSearch do
  subject(:answer) do
    described_class.call(session: session, input_value: input_value, page: page, user: user, reset_filters: reset_filters).sole.fetch(:answer)
  end

  let(:session) { {} }
  let(:input_value) { nil }
  let(:page) { nil }
  let(:user) { nil }
  let(:reset_filters) { false }

  let(:keyboard) { answer[:reply_markup][:inline_keyboard] }
  let(:feat_rows) { keyboard.select { |row| row.first[:callback_data].start_with?("feat:") } }
  let(:feat_labels) { feat_rows.map { |row| row.first[:text] } }
  let(:control_rows) { keyboard - feat_rows }

  let(:filters_button) { {text: "Фильтры 📃", callback_data: "feat_filters:"} }
  let(:reset_button) { {text: "Сбросить 🚫", callback_data: "feat_reset:"} }
  let(:sections_button) { {text: "Ко всем разделам", callback_data: "sections:"} }

  def legend_button(page)
    {text: "ℹ️ Значки", callback_data: "feat_legend:#{page}"}
  end

  it "edits the message in place" do
    expect(described_class.call(session: session)).to match([{type: :edit, answer: kind_of(Hash)}])
  end

  context "with blank input" do
    let!(:late) { create(:feat, title: "Атлет", min_level: 19, published_at: Time.current) }
    let!(:early) { create(:feat, title: "Бдительный", published_at: Time.current) }
    let!(:middle) { create(:feat, title: "Адепт", min_level: 4, published_at: Time.current) }
    let!(:middle_twin) { create(:feat, title: "Адепт", min_level: 4, published_at: Time.current) }
    let!(:draft) { create(:feat, title: "Черновик", published_at: nil) }

    it "shows the header with the count and the page" do
      expect(answer[:text]).to eq(<<~HTML.chomp)
        <b>Черты</b>
        <b>Найдено:</b> 4 · <b>Страница:</b> 1 / 1

        Выбери черту:
      HTML
    end

    it "lists published feats by level (none first), then title, then id" do
      expect(feat_rows.map { |row| row.first[:callback_data] }).to eq(
        [early, middle, middle_twin, late].map { |feat| "feat:#{feat.to_global_id}" }
      )
    end

    it "puts one feat per row" do
      expect(feat_rows).to all(have_attributes(size: 1))
    end

    it "offers filters, the legend and the sections but no reset" do
      expect(control_rows).to eq([[filters_button], [legend_button(1), sections_button]])
    end

    it "uses HTML" do
      expect(answer[:parse_mode]).to eq("HTML")
    end
  end

  describe "pages" do
    before do
      create_list(:feat, 25, published_at: Time.current)
    end

    let(:previous_link) { {text: "⬅️ Предыдущая страница", callback_data: "feat_page:#{expected_page - 1}"} }
    let(:next_link) { {text: "Следующая страница ➡️", callback_data: "feat_page:#{expected_page + 1}"} }
    let(:page_row) { control_rows.first }

    context "on the first page" do
      let(:expected_page) { 1 }

      it { expect(page_row).to eq([next_link]) }
      it { expect(feat_rows.size).to eq(10) }
    end

    context "on a middle page" do
      let(:page) { "2" }
      let(:expected_page) { 2 }

      it { expect(page_row).to eq([previous_link, next_link]) }
      it { expect(answer[:text]).to include("<b>Страница:</b> 2 / 3") }
      it { expect(control_rows.last).to eq([legend_button(2), sections_button]) }
    end

    context "on the last page" do
      let(:page) { "3" }
      let(:expected_page) { 3 }

      it { expect(page_row).to eq([previous_link]) }
      it { expect(feat_rows.size).to eq(5) }
    end

    context "past the last page" do
      let(:page) { "9" }
      let(:expected_page) { 3 }

      it "snaps to the last page" do
        expect(answer[:text]).to include("<b>Страница:</b> 3 / 3")
        expect(page_row).to eq([previous_link])
      end
    end
  end

  context "with filters in the session" do
    let(:eberron) { create(:source, title: "Эберрон", icon: "🤖") }
    let!(:matching) { create(:feat, title: "Метка бури", source: eberron, published_at: Time.current) }
    let!(:other) { create(:feat, title: "Бдительный", published_at: Time.current) }
    let(:session) { {"feat_filters" => {"source" => [eberron.id.to_s]}} }

    it "lists only the matching feats" do
      expect(feat_rows.map { |row| row.first[:callback_data] }).to eq(["feat:#{matching.to_global_id}"])
    end

    it "shows the applied filters" do
      expect(answer[:text]).to eq(<<~HTML.chomp)
        <b>Черты</b>
        <b>Найдено:</b> 1 · <b>Страница:</b> 1 / 1
        <b>Фильтров выбрано: 1</b>
        1. <b>Источник</b>: <i>🤖 Эберрон</i>

        Выбери черту:
      HTML
    end

    it "offers the reset next to the filters" do
      expect(control_rows.first).to eq([filters_button, reset_button])
    end

    context "when nothing matches" do
      let(:session) { {"feat_filters" => {"source" => [eberron.id.to_s], "level" => ["1"]}} }
      let!(:matching) { create(:feat, title: "Метка бури", source: eberron, min_level: 4, published_at: Time.current) }

      it "says so instead of the page counter" do
        expect(answer[:text]).to eq(<<~HTML.chomp)
          <b>Черты</b>
          Ничего не найдено — измени или сбрось фильтры.
          <b>Фильтров выбрано: 2</b>
          1. <b>Источник</b>: <i>🤖 Эберрон</i>
          2. <b>Уровень</b>: <i>доступно на 1-м</i>
        HTML
      end

      it "has no feat and no page rows" do
        expect(keyboard).to eq([[filters_button, reset_button], [legend_button(1), sections_button]])
      end
    end

    context "when the filters are reset" do
      let(:reset_filters) { true }

      it "lists every feat again" do
        expect(feat_rows.size).to eq(2)
      end

      it "drops the filters from the session" do
        answer

        expect(session).not_to have_key("feat_filters")
      end

      it "does not offer the reset" do
        expect(control_rows.first).to eq([filters_button])
      end
    end
  end

  describe "the feat button" do
    let!(:feat) do
      create(:feat, title: "Старшая метка бури", source: source, min_level: min_level, requirement_kinds: requirement_kinds, published_at: Time.current)
    end
    let(:source) { create(:source, icon: "🤖") }
    let(:min_level) { 4 }
    let(:requirement_kinds) { %w[setting feat ability_score] }

    it "shows the level, the source icon and the requirement icons" do
      expect(feat_labels).to eq(["[4] 🤖 Старшая метка бури 🔢 🔗"])
    end

    context "without a level and an icon" do
      let(:source) { create(:source, icon: nil) }
      let(:min_level) { nil }
      let(:requirement_kinds) { [] }

      it { expect(feat_labels).to eq(["Старшая метка бури"]) }
    end

    context "when the feat is a favorite" do
      let(:user) { create(:telegram_user) }

      before { create(:favorite, telegram_user: user, favoritable: feat) }

      it { expect(feat_labels).to eq(["⭐ [4] 🤖 Старшая метка бури 🔢 🔗"]) }
    end
  end

  context "when a feat is selected" do
    let(:feat) do
      create(
        :feat,
        title: "Старшая метка бури",
        description: "**Текст**",
        feat_type: create(:feat_type, title: "Общая черта"),
        source: create(:source, title: "Эберрон", icon: "🤖"),
        feat_group: feat_group,
        published_at: Time.current
      )
    end
    let(:feat_group) { create(:feat_group, title: "Драконьи метки") }
    let(:input_value) { feat.to_global_id.to_s }

    it "renders the card with its header" do
      expect(answer).to eq(
        text: "<b>🤖 Старшая метка бури</b>\n<i>Общая черта · Эберрон · Драконьи метки</i>\n\n<b>Текст</b>",
        reply_markup: {inline_keyboard: [[Presenters::LeafCard::GO_BACK_BUTTON]]},
        parse_mode: "HTML"
      )
    end

    context "without a group" do
      let(:feat_group) { nil }

      it { expect(answer[:text]).to start_with("<b>🤖 Старшая метка бури</b>\n<i>Общая черта · Эберрон</i>\n") }
    end

    context "when the user may use favorites" do
      let(:user) { create(:telegram_user) }

      it "puts the favorite button on the card" do
        expect(keyboard.first).to eq([{text: "⭐ В избранное", callback_data: "fav:#{feat.to_global_id}"}])
      end
    end

    context "when the feat was deleted" do
      before { feat.destroy! }

      it "falls back to the list" do
        expect(answer[:text]).to start_with("<b>Черты</b>")
      end
    end
  end

  describe "buttons from older versions of the section" do
    let!(:feat) { create(:feat, published_at: Time.current) }
    let(:session) { {"feat_filters" => {"level" => ["4"]}} }

    [
      "general",
      "origin",
      "search_by_characteristic",
      "not-a-gid"
    ].each do |legacy_input|
      context "with #{legacy_input}" do
        let(:input_value) { legacy_input }

        it "shows the list with the current filters" do
          expect(answer[:text]).to start_with("<b>Черты</b>\n<b>Найдено:</b> 1 · <b>Страница:</b> 1 / 1\n<b>Фильтров выбрано: 1</b>")
        end
      end
    end

    context "with a characteristic GlobalID" do
      let(:input_value) { Characteristic.ordered.first.to_global_id.to_s }

      it { expect(answer[:text]).to start_with("<b>Черты</b>") }
    end
  end
end
