require "rails_helper"

RSpec.describe BotCommands::FeatLegend do
  subject(:answer) { described_class.call(page: page).sole.fetch(:answer) }

  let(:page) { "3" }

  let!(:core) { create(:source, title: "Основные книги 2024", icon: nil, books: "Книга игрока", position: 1) }
  let!(:eberron) { create(:source, title: "Эберрон", icon: "🤖", books: "Forge of the Artificer & Co", position: 2) }
  let!(:unused) { create(:source, title: "Лорвин", icon: "🧚", books: "Lorwyn", position: 3) }

  before do
    create(:feat, source: eberron, published_at: Time.current)
    create(:feat, source: core, published_at: Time.current)
    create(:feat, source: unused, published_at: nil)
  end

  it "explains the icons of the sources published feats use, then the requirement icons" do
    expect(answer[:text]).to eq(<<~HTML.chomp)
      <b>Значки в списке черт</b>

      <b>Источник</b>
      без значка — Основные книги 2024: Книга игрока
      🤖 Эберрон — Forge of the Artificer &amp; Co

      <b>Требования</b>
      🔢 требует значение характеристики 13+ (не путать с «повышает»)
      🪄 требует умение заклинателя
      🛡️ требует владения снаряжением
      🧬 требует определённый вид
      🔗 требует другую черту

      [4] — минимальный уровень персонажа
      ⭐ — черта в избранном
    HTML
  end

  it "leads back to the list page it was opened from" do
    expect(answer[:reply_markup]).to eq(inline_keyboard: [[{text: "⬅️ К списку", callback_data: "feat_page:3"}]])
  end

  context "without a page" do
    let(:page) { nil }

    it { expect(answer[:reply_markup][:inline_keyboard].first.first[:callback_data]).to eq("feat_page:1") }
  end

  context "with a source without books" do
    before { eberron.update!(books: nil) }

    it { expect(answer[:text]).to include("\n🤖 Эберрон\n") }
  end
end
