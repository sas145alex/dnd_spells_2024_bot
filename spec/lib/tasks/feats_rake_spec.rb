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
