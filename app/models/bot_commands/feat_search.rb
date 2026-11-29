module BotCommands
  # The feat section: one paged list of every published feat, narrowed by the session filters
  # (BotCommands::FeatFilters), and the feat card. Any input that is not a feat GlobalID — blank,
  # or a button from an older version of the section (a category, the characteristic search) —
  # shows the list, so stale buttons in old messages still lead somewhere.
  class FeatSearch < BaseCommand
    FEATS_PER_PAGE = 10
    PAGE_PREFIX = "feat_page".freeze
    HEADER = "Черты".freeze
    EMPTY_TEXT = "Ничего не найдено — измени или сбрось фильтры.".freeze
    LEGEND_SYMBOL = "ℹ️".freeze

    def initialize(session:, input_value: nil, page: nil, user: nil, reset_filters: false)
      @session = session
      @input_value = input_value.to_s
      @page = page.to_i.positive? ? page.to_i : 1
      @user = user
      @reset_filters = reset_filters
    end

    def call
      reset! if reset_filters
      answer = selected_object ? render_card : render_list
      [{type: :edit, answer: answer}]
    end

    private

    attr_reader :session, :input_value, :page, :reset_filters

    def reset!
      filters.reset
      filters.save!
    end

    def render_card
      Presenters::LeafCard.call(object: selected_object, user: user, mention_columns: 4)
    end

    def render_list
      inline_keyboard = keyboard_options(paged_feats.map(&:decorate), title_method: :list_title).in_groups_of(1, false)
      page_links = links_to_pages(paged_feats, PAGE_PREFIX)
      inline_keyboard.append(page_links) if page_links.any?
      inline_keyboard.append([filters_button, (reset_button if filters.active?)].compact)
      inline_keyboard.append([legend_button, sections_button])

      {text: list_text, reply_markup: {inline_keyboard: inline_keyboard}, parse_mode: parse_mode}
    end

    def list_text
      lines = ["<b>#{HEADER}</b>"]
      if paged_feats.total_count.zero?
        lines << EMPTY_TEXT
      else
        lines << "<b>Найдено:</b> #{paged_feats.total_count} · <b>Страница:</b> #{paged_feats.current_page} / #{paged_feats.total_pages}"
      end
      lines << FeatFilters::DisplayFilters.call(filters.to_h) if filters.active?
      lines << "" << "Выбери черту:" unless paged_feats.total_count.zero?
      lines.join("\n")
    end

    def filters_button
      {text: "Фильтры #{FILTERS_PAGE_SYMBOL}", callback_data: "feat_filters:"}
    end

    def reset_button
      {text: "Сбросить #{FeatFilters::RESET_SYMBOL}", callback_data: "feat_reset:"}
    end

    def legend_button
      {text: "#{LEGEND_SYMBOL} Значки", callback_data: "#{FeatLegend::CALLBACK_PREFIX}:#{paged_feats.current_page}"}
    end

    def sections_button
      {text: "Ко всем разделам", callback_data: "sections:"}
    end

    # A page past the end (filters narrowed since the page was shown, then "Назад") snaps to the
    # last page instead of rendering an empty one.
    def paged_feats
      @paged_feats ||= begin
        paged = feats_scope.page(page).per(FEATS_PER_PAGE)
        paged = feats_scope.page(paged.total_pages).per(FEATS_PER_PAGE) if paged.out_of_range? && paged.total_pages.positive?
        paged
      end
    end

    def feats_scope
      scope = ::Feat.published
        .preload(:source)
        .order(::Feat.arel_table[:min_level].asc.nulls_first, :title, :id)
      FeatFilters::ApplyFilters.call(scope: scope, filters: filters.to_h)
    end

    def filters
      @filters ||= FeatFilters::State.new(session)
    end

    def selected_object
      return @selected_object if defined?(@selected_object)

      @selected_object = GlobalID::Locator.locate(input_value, only: ::Feat)&.decorate
    rescue ActiveRecord::RecordNotFound
      @selected_object = nil
    end

    def callback_prefix
      "feat"
    end
  end
end
