require "rails_helper"

RSpec.describe BotCommands::FeatFilters::State do
  subject(:state) { described_class.new(session) }

  let(:session) { {described_class::KEY => stored} }
  let(:stored) { {} }
  let(:source) { create(:source) }
  let(:other_source) { create(:source) }

  describe "reading the session" do
    subject(:filters) { state.to_h }

    let(:stored) { {"source" => [source.id.to_s], "level" => ["8"], "req" => %w[feat none]} }

    it { is_expected.to eq(stored) }

    context "with an unknown dimension" do
      let(:stored) { {"faction" => ["1"], "source" => [source.id.to_s]} }

      it { is_expected.to eq("source" => [source.id.to_s]) }
    end

    context "with an id that no longer exists" do
      let(:stored) { {"source" => [source.id.to_s, "0", "abc"]} }

      it { is_expected.to eq("source" => [source.id.to_s]) }
    end

    context "with an unknown requirement kind" do
      let(:stored) { {"req" => %w[faction feat]} }

      it { is_expected.to eq("req" => %w[feat]) }
    end

    context "with an impossible level" do
      let(:stored) { {"level" => ["99"]} }

      it { is_expected.to eq({}) }
    end

    context "with several levels" do
      let(:stored) { {"level" => %w[4 8]} }

      it { is_expected.to eq("level" => %w[8]) }
    end

    context "with integer values and symbol keys" do
      let(:stored) { {source: [source.id]} }

      it { is_expected.to eq("source" => [source.id.to_s]) }
    end

    context "with something that is not a hash" do
      let(:stored) { "garbage" }

      it { is_expected.to eq({}) }
    end

    context "without the key" do
      let(:session) { {} }

      it { is_expected.to eq({}) }
    end
  end

  describe "#active? and #count" do
    let(:stored) { {"source" => [source.id.to_s, other_source.id.to_s], "level" => ["4"]} }

    it { is_expected.to be_active }
    it { expect(state.count).to eq(2) }

    context "without filters" do
      let(:stored) { {} }

      it { is_expected.not_to be_active }
      it { expect(state.count).to eq(0) }
    end
  end

  describe "#toggle" do
    let(:stored) { {"source" => [source.id.to_s]} }

    it "adds a value next to the selected ones" do
      state.toggle("source", other_source.id)

      expect(state.selected("source")).to eq([source.id.to_s, other_source.id.to_s])
    end

    it "removes a selected value" do
      state.toggle("source", source.id.to_s)

      expect(state.to_h).to eq({})
    end

    it "ignores a value that does not exist" do
      expect(state.toggle("source", "0")).to be(false)
      expect(state.to_h).to eq(stored)
    end

    it "ignores an unknown dimension" do
      expect(state.toggle("faction", "1")).to be(false)
      expect(state.to_h).to eq(stored)
    end

    context "for the level" do
      let(:stored) { {"level" => ["4"]} }

      it "replaces the selected level" do
        state.toggle("level", "8")

        expect(state.selected("level")).to eq(["8"])
      end

      it "unselects the same level" do
        state.toggle("level", "4")

        expect(state.selected("level")).to eq([])
      end
    end
  end

  describe "#clear and #reset" do
    let(:stored) { {"source" => [source.id.to_s], "level" => ["4"]} }

    it "clears one dimension" do
      state.clear("source")

      expect(state.to_h).to eq("level" => ["4"])
    end

    it "clears everything" do
      state.reset

      expect(state.to_h).to eq({})
    end
  end

  describe "#save!" do
    let(:stored) { {"source" => [source.id.to_s]} }

    it "reassigns the whole value" do
      original = session[described_class::KEY]
      state.toggle("level", "4")
      state.save!

      expect(session[described_class::KEY]).to eq("source" => [source.id.to_s], "level" => ["4"])
      expect(session[described_class::KEY]).not_to be(original)
    end

    it "drops the key once nothing is selected" do
      state.reset
      state.save!

      expect(session).not_to have_key(described_class::KEY)
    end
  end

  describe "a round trip through the Telegram session store" do
    let(:store) { ActiveSupport::Cache::MemoryStore.new }

    def build_session
      Telegram::Bot::UpdatesController::Session::SessionHash.new(store, "bot:42")
    end

    it "keeps the filters between updates" do
      first = build_session
      writer = described_class.new(first)
      writer.toggle("source", source.id)
      writer.toggle("level", "8")
      writer.save!
      first.commit

      expect(described_class.new(build_session).to_h).to eq("source" => [source.id.to_s], "level" => ["8"])
    end

    it "forgets the filters after a reset" do
      first = build_session
      first[described_class::KEY] = {"source" => [source.id.to_s]}
      first.commit

      second = build_session
      reset = described_class.new(second)
      reset.reset
      reset.save!
      second.commit

      expect(build_session.to_hash).not_to have_key(described_class::KEY)
    end
  end
end
