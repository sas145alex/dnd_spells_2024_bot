module BotCommands
  # "ℹ️ Значки": what the icons on the feat list buttons mean. Not remembered in the history — its
  # only way out is the direct button back to the list page it was opened from.
  class FeatLegend < BaseCommand
    CALLBACK_PREFIX = "feat_legend".freeze
    REQUIREMENT_LINES = {
      "ability_score" => "требует значение характеристики 13+ (не путать с «повышает»)",
      "spellcasting" => "требует умение заклинателя",
      "proficiency" => "требует владения снаряжением",
      "species" => "требует определённый вид",
      "feat" => "требует другую черту"
    }.freeze

    def initialize(page: nil)
      @page = page.to_i.positive? ? page.to_i : 1
    end

    def call
      [{type: :edit, answer: {text: text, reply_markup: {inline_keyboard: [[back_button]]}, parse_mode: parse_mode}}]
    end

    private

    attr_reader :page

    def text
      [
        "<b>Значки в списке черт</b>",
        "",
        "<b>Источник</b>",
        *source_lines,
        "",
        "<b>Требования</b>",
        *FeatDecorator::REQUIREMENT_ICONS.map { |kind, icon| "#{icon} #{REQUIREMENT_LINES.fetch(kind)}" },
        "",
        "[4] — минимальный уровень персонажа",
        "#{::Favorites::Marks::SYMBOL} — черта в избранном"
      ].join("\n")
    end

    # Only the sources published feats come from, so the legend never explains an icon the list
    # cannot show.
    def source_lines
      Source.ordered.where(id: ::Feat.published.unscope(:order).select(:source_id)).map do |source|
        title = ERB::Util.html_escape(source.title)
        books = ERB::Util.html_escape(source.books) if source.books.present?
        if source.icon.present?
          [("#{source.icon} #{title}"), books].compact.join(" — ")
        else
          "без значка — #{[title, books].compact.join(': ')}"
        end
      end
    end

    def back_button
      {text: "#{PREVIOUS_PAGE_SYMBOL} К списку", callback_data: "#{FeatSearch::PAGE_PREFIX}:#{page}"}
    end

    def callback_prefix
      CALLBACK_PREFIX
    end
  end
end
