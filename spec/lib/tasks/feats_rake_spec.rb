require "rails_helper"
require "rake"

RSpec.describe "rake feats:prefill" do
  subject(:run_task) { Rake::Task["feats:prefill"].execute }

  let!(:source) { create(:source, code: Source::CORE_CODE) }
  let!(:feat) { create(:feat, title: "Бдительный", description: "*Требования: уровень 4+*") }
  let(:system_user) { create(:admin_user) }

  before(:context) do
    Rails.application.load_tasks unless Rake::Task.task_defined?("feats:prefill")
  end

  before do
    allow($stdout).to receive(:puts)
    # AdminUser.system_user is memoized per process, so a record another spec created and rolled
    # back may still be cached there.
    allow(AdminUser).to receive(:system_user).and_return(system_user)
  end

  around do |example|
    original = ENV.to_h.slice("APPLY", "OVERWRITE")
    example.run
  ensure
    ENV.delete("APPLY")
    ENV.delete("OVERWRITE")
    ENV.update(original)
  end

  it "does not write without APPLY" do
    expect { run_task }.not_to change { feat.reload.min_level }
  end

  it "prints the report" do
    run_task

    expect($stdout).to have_received(:puts).with(start_with("ПРОБНЫЙ ПРОГОН"))
  end

  context "with APPLY=1" do
    before { ENV["APPLY"] = "1" }

    it "writes the markup" do
      expect { run_task }.to change { feat.reload.min_level }.from(nil).to(4)
    end

    it "fills the source" do
      expect { run_task }.to change { feat.reload.source }.from(nil).to(source)
    end

    it "marks the feat as changed by the system user" do
      expect { run_task }.to change { feat.reload.updated_by }.from(nil).to(system_user)
    end
  end

  context "with APPLY=1 and OVERWRITE=1" do
    before do
      feat.update!(min_level: 12)
      ENV["APPLY"] = "1"
      ENV["OVERWRITE"] = "1"
    end

    it "recomputes a filled field" do
      expect { run_task }.to change { feat.reload.min_level }.from(12).to(4)
    end
  end
end

RSpec.describe "rake feats:strip_source_icons" do
  subject(:run_task) { Rake::Task["feats:strip_source_icons"].execute }

  let(:source) { create(:source, icon: "🤖") }
  let!(:feat) { create(:feat, title: "Метка бури", source: source) }
  let!(:untouched) { create(:feat, title: "🐉 Без источника", source: nil) }

  before(:context) do
    Rails.application.load_tasks unless Rake::Task.task_defined?("feats:strip_source_icons")
  end

  before do
    allow($stdout).to receive(:puts)
    # Titles written before the callback existed still carry the icon.
    feat.update_columns(title: "🤖 Метка бури", searchable_title: "🤖 метка бури")
  end

  around do |example|
    original = ENV.to_h.slice("APPLY")
    example.run
  ensure
    ENV.delete("APPLY")
    ENV.update(original)
  end

  it "does not write without APPLY" do
    expect { run_task }.not_to change { feat.reload.title }
  end

  it "lists the titles it would strip" do
    run_task

    expect($stdout).to have_received(:puts).with("  ##{feat.id} 🤖 Метка бури → Метка бури")
    expect($stdout).to have_received(:puts).with(start_with("DRY RUN: 1 titles"))
  end

  context "with APPLY=1" do
    before { ENV["APPLY"] = "1" }

    it "strips the icon" do
      expect { run_task }.to change { feat.reload.title }.to("Метка бури")
    end

    it "rebuilds the search column and document" do
      run_task

      expect(feat.reload.searchable_title).to eq("метка бури")
      expect(PgSearch::Document.where(searchable: feat).pluck(:content)).to eq(["метка бури"])
    end

    it "leaves a feat without a source alone" do
      expect { run_task }.not_to change { untouched.reload.title }
    end
  end
end
