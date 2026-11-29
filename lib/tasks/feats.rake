namespace :feats do
  desc "Prefill feat source/type/min_level/requirement_kinds from title icons and description headers (dry run; APPLY=1 writes, OVERWRITE=1 recomputes filled fields)"
  task prefill: :environment do
    result = Feat::Prefill.call(apply: ENV["APPLY"] == "1", overwrite: ENV["OVERWRITE"] == "1")
    puts result.report
  end

  desc "Strip the leading source icon from feat titles; the bot renders it from the source (dry run; APPLY=1 writes)"
  task strip_source_icons: :environment do
    apply = ENV["APPLY"] == "1"
    changed = 0

    Feat.transaction do
      Feat.where.not(source_id: nil).includes(:source).find_each do |feat|
        stripped = feat.source.strip_icon_from(feat.title)
        next if stripped == feat.title

        changed += 1
        puts "  ##{feat.id} #{feat.title} → #{stripped}"
        # The before_validation callback does the stripping, and saving refreshes searchable_title
        # and the pg_search document with it. updated_by is left alone: it tells reviewed feats apart.
        feat.save! if apply
      end
    end

    puts apply ? "APPLIED: #{changed} titles stripped" : "DRY RUN: #{changed} titles would be stripped (APPLY=1 to write)"
  end
end
