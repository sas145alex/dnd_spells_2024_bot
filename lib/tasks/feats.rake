namespace :feats do
  desc "Prefill feat source/type/min_level/requirement_kinds from title icons and description headers (dry run; APPLY=1 writes, OVERWRITE=1 recomputes filled fields)"
  task prefill: :environment do
    result = Feat::Prefill.call(apply: ENV["APPLY"] == "1", overwrite: ENV["OVERWRITE"] == "1")
    puts result.report
  end
end
