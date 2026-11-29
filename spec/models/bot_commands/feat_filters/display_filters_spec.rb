require "rails_helper"

RSpec.describe BotCommands::FeatFilters::DisplayFilters do
  subject { described_class.call(filters) }

  let(:eberron) { create(:source, title: "Эберрон", icon: "🤖", position: 2) }
  let(:ravenloft) { create(:source, title: "Равенлофт", icon: "🧛‍♂️", position: 3) }
  let(:filters) { {"level" => ["8"], "source" => [ravenloft.id.to_s, eberron.id.to_s]} }

  it "numbers the filters in the menu order and joins values with «или»" do
    is_expected.to eq(<<~HTML.chomp)
      <b>Фильтров выбрано: 2</b>
      1. <b>Источник</b>: <i>🤖 Эберрон или 🧛‍♂️ Равенлофт</i>
      2. <b>Уровень</b>: <i>доступно на 8-м</i>
    HTML
  end

  context "with requirement kinds" do
    let(:filters) { {"req" => %w[feat none]} }

    it { is_expected.to include("1. <b>Требования</b>: <i>Без особых требований или 🔗 Другая черта</i>") }
  end

  context "with a title typed into the admin" do
    let(:filters) { {"group" => [create(:feat_group, title: "Арфисты <& Co>").id.to_s]} }

    it { is_expected.to include("<i>Арфисты &lt;&amp; Co&gt;</i>") }
  end

  context "without filters" do
    let(:filters) { {} }

    it { is_expected.to eq("") }
  end
end
