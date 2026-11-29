require "rails_helper"

RSpec.describe BotCommands::FeatFilters do
  subject(:answer) { described_class.call(session: session, input_value: input_value, step: step).sole.fetch(:answer) }

  let(:session) { {} }
  let(:input_value) { nil }
  let(:step) { nil }
  let(:keyboard) { answer[:reply_markup][:inline_keyboard] }

  let(:eberron) { create(:source, title: "Эберрон", icon: "🤖", position: 1) }
  let(:ravenloft) { create(:source, title: "Равенлофт", icon: "🧛‍♂️", position: 2) }
  let!(:storm_mark) { create(:feat, source: eberron, min_level: 4, published_at: Time.current) }
  let!(:survivor) { create(:feat, source: ravenloft, published_at: Time.current) }

  it "edits the message in place" do
    expect(described_class.call(session: session)).to match([{type: :edit, answer: kind_of(Hash)}])
  end

  describe "the menu" do
    it "shows the count of matching feats" do
      expect(answer[:text]).to eq("<b>Фильтры черт</b>\n<b>Найдено:</b> 2\n\nВыбери фильтр:")
    end

    it "lists the dimensions two per row and the show button" do
      expect(keyboard).to eq([
        [{text: "Тип", callback_data: "feat_filters:type"}, {text: "Источник", callback_data: "feat_filters:source"}],
        [{text: "Группа", callback_data: "feat_filters:group"}, {text: "Повышает", callback_data: "feat_filters:ability"}],
        [{text: "Требования", callback_data: "feat_filters:req"}, {text: "Уровень", callback_data: "feat_filters:level"}],
        [{text: "Показать черты (2)", callback_data: "feat_page:1"}]
      ])
    end

    context "with filters selected" do
      let(:session) { {"feat_filters" => {"source" => [eberron.id.to_s, ravenloft.id.to_s], "level" => ["1"]}} }

      it "shows the summary" do
        expect(answer[:text]).to eq(<<~HTML.chomp)
          <b>Фильтры черт</b>
          <b>Найдено:</b> 1
          <b>Фильтров выбрано: 2</b>
          1. <b>Источник</b>: <i>🤖 Эберрон или 🧛‍♂️ Равенлофт</i>
          2. <b>Уровень</b>: <i>доступно на 1-м</i>

          Выбери фильтр:
        HTML
      end

      it "marks the dimensions with their number of values and offers a reset" do
        expect(keyboard).to eq([
          [{text: "Тип", callback_data: "feat_filters:type"}, {text: "Источник ✅2", callback_data: "feat_filters:source"}],
          [{text: "Группа", callback_data: "feat_filters:group"}, {text: "Повышает", callback_data: "feat_filters:ability"}],
          [{text: "Требования", callback_data: "feat_filters:req"}, {text: "Уровень ✅1", callback_data: "feat_filters:level"}],
          [{text: "Сбросить все 🚫", callback_data: "feat_filter_clear:all"}],
          [{text: "Показать черты (1)", callback_data: "feat_page:1"}]
        ])
      end
    end

    context "with an unknown dimension" do
      let(:input_value) { "faction" }

      it { expect(answer[:text]).to start_with("<b>Фильтры черт</b>") }
    end
  end

  describe "the values screen" do
    let(:input_value) { "source" }

    it "explains that several values can be picked" do
      expect(answer[:text]).to eq("<b>Фильтр «Источник»</b> — можно выбрать несколько\n<b>Найдено:</b> 2")
    end

    it "lists the values two per row with the way back" do
      expect(keyboard).to eq([
        [
          {text: "🤖 Эберрон", callback_data: "feat_filter_set:source:1:#{eberron.id}"},
          {text: "🧛‍♂️ Равенлофт", callback_data: "feat_filter_set:source:1:#{ravenloft.id}"}
        ],
        [{text: "⬅️ К фильтрам", callback_data: "feat_filters:"}, {text: "Показать (2)", callback_data: "feat_page:1"}]
      ])
    end

    context "with a selected value" do
      let(:session) { {"feat_filters" => {"source" => [ravenloft.id.to_s]}} }

      it "ticks it and offers to clear the filter" do
        expect(keyboard).to eq([
          [
            {text: "🤖 Эберрон", callback_data: "feat_filter_set:source:1:#{eberron.id}"},
            {text: "✅ 🧛‍♂️ Равенлофт", callback_data: "feat_filter_set:source:1:#{ravenloft.id}"}
          ],
          [{text: "Очистить «Источник» 🚫", callback_data: "feat_filter_clear:source"}],
          [{text: "⬅️ К фильтрам", callback_data: "feat_filters:"}, {text: "Показать (1)", callback_data: "feat_page:1"}]
        ])
      end
    end

    %w[type group ability req level].each do |dimension|
      context "for #{dimension}" do
        let(:input_value) { dimension }

        it "renders the values" do
          expect(answer[:text]).to start_with("<b>Фильтр «#{described_class::DIMENSIONS[dimension]}»</b>")
          expect(keyboard.last.last).to eq(text: "Показать (2)", callback_data: "feat_page:1")
        end
      end
    end

    context "for the level" do
      let(:input_value) { "level" }

      it "explains the single value" do
        expect(answer[:text]).to start_with("<b>Фильтр «Уровень»</b> — черты с требованием уровня не выше выбранного")
      end
    end

    context "with more values than fit on a page" do
      let(:input_value) { "group:#{value_page}" }
      let(:value_page) { 2 }
      let!(:groups) { Array.new(23) { |index| create(:feat_group, title: format("Группа %02d", index), position: index) } }

      before { groups.each { |group| create(:feat, feat_group: group, published_at: Time.current) } }

      it "shows the requested page" do
        expect(keyboard.first.map { |button| button[:text] }).to eq(["Группа 20", "Группа 21"])
      end

      it "links the pages" do
        expect(keyboard[-2]).to eq([{text: "⬅️", callback_data: "feat_filters:group:1"}])
      end

      it "keeps the page in the toggle buttons" do
        expect(keyboard.first.first[:callback_data]).to eq("feat_filter_set:group:2:#{groups[20].id}")
      end

      context "on the first page" do
        let(:value_page) { 1 }

        it "shows ten rows and links the next page" do
          expect(keyboard.first(10).flatten.size).to eq(20)
          expect(keyboard[10]).to eq([{text: "➡️", callback_data: "feat_filters:group:2"}])
        end
      end

      context "past the last page" do
        let(:value_page) { 7 }

        it "snaps to the last page" do
          expect(keyboard.first.first[:callback_data]).to eq("feat_filter_set:group:2:#{groups[20].id}")
        end
      end
    end
  end

  describe "toggling a value" do
    let(:step) { :toggle }
    let(:input_value) { "source:1:#{eberron.id}" }

    it "selects it" do
      answer

      expect(session).to eq("feat_filters" => {"source" => [eberron.id.to_s]})
    end

    it "redraws the same values screen" do
      expect(answer[:text]).to start_with("<b>Фильтр «Источник»</b>")
      expect(keyboard.first.first[:text]).to eq("✅ 🤖 Эберрон")
    end

    it "updates the count" do
      expect(answer[:text]).to include("<b>Найдено:</b> 1")
    end

    context "when the value is already selected" do
      let(:session) { {"feat_filters" => {"source" => [eberron.id.to_s, ravenloft.id.to_s]}} }

      it "unselects it" do
        answer

        expect(session).to eq("feat_filters" => {"source" => [ravenloft.id.to_s]})
      end
    end

    context "when it was the last selected value" do
      let(:session) { {"feat_filters" => {"source" => [eberron.id.to_s]}} }

      it "drops the filters from the session" do
        answer

        expect(session).to eq({})
      end
    end

    context "for the level" do
      let(:input_value) { "level:1:8" }
      let(:session) { {"feat_filters" => {"level" => ["4"]}} }

      it "replaces the selected level" do
        answer

        expect(session).to eq("feat_filters" => {"level" => ["8"]})
      end

      context "when the same level is picked again" do
        let(:input_value) { "level:1:4" }

        it "unselects it" do
          answer

          expect(session).to eq({})
        end
      end
    end

    context "with a value that does not exist" do
      let(:input_value) { "source:1:0" }
      let(:session) { {"feat_filters" => {"level" => ["4"]}} }

      it "leaves the session alone" do
        expect { answer }.not_to change { session.deep_dup }
      end
    end

    context "with an unknown dimension" do
      let(:input_value) { "faction:1:1" }

      it "leaves the session alone and shows the menu" do
        expect { answer }.not_to change { session.deep_dup }
        expect(answer[:text]).to start_with("<b>Фильтры черт</b>")
      end
    end
  end

  describe "clearing" do
    let(:step) { :clear }
    let(:session) { {"feat_filters" => {"source" => [eberron.id.to_s], "level" => ["4"]}} }

    context "one filter" do
      let(:input_value) { "source" }

      it "clears it" do
        answer

        expect(session).to eq("feat_filters" => {"level" => ["4"]})
      end

      it "shows its values screen" do
        expect(answer[:text]).to start_with("<b>Фильтр «Источник»</b>")
      end
    end

    context "every filter" do
      let(:input_value) { "all" }

      it "clears everything" do
        answer

        expect(session).to eq({})
      end

      it "shows the menu" do
        expect(answer[:text]).to start_with("<b>Фильтры черт</b>\n<b>Найдено:</b> 2")
      end
    end

    context "with an unknown dimension" do
      let(:input_value) { "faction" }

      it "leaves the session alone" do
        expect { answer }.not_to change { session.deep_dup }
      end
    end
  end
end
