module BotCommands
  # The filter screens of the feat section: a menu of dimensions and, per dimension, a paged list
  # of values to tick. Unlike the spell filters, a dimension takes several values (ORed); ticking
  # one redraws the same values screen. The state lives in the session (FeatFilters::State), the
  # list itself is BotCommands::FeatSearch.
  #
  #   feat_filters:                          → menu
  #   feat_filters:<dim>[:<vpage>]           → values of <dim>
  #   feat_filter_set:<dim>:<vpage>:<value>  → toggle <value>, redraw that values page (step :toggle)
  #   feat_filter_clear:<dim> | :all         → clear <dim> (its screen) or everything (menu) (step :clear)
  class FeatFilters < BaseCommand
    DIMENSIONS = {
      "type" => "Тип",
      "source" => "Источник",
      "group" => "Группа",
      "ability" => "Повышает",
      "req" => "Требования",
      "level" => "Уровень"
    }.freeze
    VALUES_PER_PAGE = 20
    VALUE_COLUMNS = 2
    SELECTED_SYMBOL = "✅".freeze
    RESET_SYMBOL = "🚫".freeze
    CLEAR_ALL = "all".freeze
    SET_PREFIX = "feat_filter_set".freeze
    CLEAR_PREFIX = "feat_filter_clear".freeze

    def initialize(session:, input_value: nil, step: nil)
      @session = session
      @input_value = input_value.to_s
      @step = step
    end

    def call
      [{type: :edit, answer: answer}]
    end

    private

    attr_reader :session, :input_value, :step

    def answer
      case step
      when :toggle then toggle
      when :clear then clear
      else browse
      end
    end

    def browse
      dimension, value_page = input_value.split(":", 2)
      return render_menu unless known_dimension?(dimension)

      render_values(dimension, value_page)
    end

    def toggle
      dimension, value_page, value = input_value.split(":", 3)
      return render_menu unless known_dimension?(dimension)

      state.save! if state.toggle(dimension, value)
      render_values(dimension, value_page)
    end

    def clear
      if input_value == CLEAR_ALL
        state.reset
        state.save!
        return render_menu
      end
      return render_menu unless known_dimension?(input_value)

      state.clear(input_value)
      state.save!
      render_values(input_value, nil)
    end

    def render_menu
      options = DIMENSIONS.map do |dimension, title|
        count = state.selected(dimension).size
        {
          text: count.positive? ? "#{title} #{SELECTED_SYMBOL}#{count}" : title,
          callback_data: "#{callback_prefix}:#{dimension}"
        }
      end

      inline_keyboard = options.in_groups_of(2, false)
      inline_keyboard.append([{text: "Сбросить все #{RESET_SYMBOL}", callback_data: "#{CLEAR_PREFIX}:#{CLEAR_ALL}"}]) if state.active?
      inline_keyboard.append([show_feats_button("Показать черты (#{found_count})")])

      text = [
        "<b>Фильтры черт</b>",
        "<b>Найдено:</b> #{found_count}",
        display_filters.presence,
        "",
        "Выбери фильтр:"
      ].compact.join("\n")

      {text: text, reply_markup: {inline_keyboard: inline_keyboard}, parse_mode: parse_mode}
    end

    def render_values(dimension, value_page)
      values = Values.call(dimension)
      paged = paginate(values, value_page.presence || 1)
      paged = paginate(values, paged.total_pages) if paged.out_of_range? && paged.total_pages.positive?
      selected = state.selected(dimension)

      options = paged.map do |value, label|
        {
          text: value.in?(selected) ? "#{SELECTED_SYMBOL} #{label}" : label,
          callback_data: "#{SET_PREFIX}:#{dimension}:#{paged.current_page}:#{value}"
        }
      end

      inline_keyboard = options.in_groups_of(VALUE_COLUMNS, false)
      page_links = value_page_links(dimension, paged)
      inline_keyboard.append(page_links) if page_links.any?
      if selected.any?
        inline_keyboard.append([{text: "Очистить «#{DIMENSIONS[dimension]}» #{RESET_SYMBOL}", callback_data: "#{CLEAR_PREFIX}:#{dimension}"}])
      end
      inline_keyboard.append([
        {text: "#{PREVIOUS_PAGE_SYMBOL} К фильтрам", callback_data: "#{callback_prefix}:"},
        show_feats_button("Показать (#{found_count})")
      ])

      text = <<~HTML.chomp
        <b>Фильтр «#{DIMENSIONS[dimension]}»</b> — #{values_hint(dimension)}
        <b>Найдено:</b> #{found_count}
      HTML

      {text: text, reply_markup: {inline_keyboard: inline_keyboard}, parse_mode: parse_mode}
    end

    def paginate(values, page)
      Kaminari.paginate_array(values).page(page).per(VALUES_PER_PAGE)
    end

    def values_hint(dimension)
      if dimension.in?(State::SINGLE_VALUE_DIMENSIONS)
        "черты с требованием уровня не выше выбранного"
      else
        "можно выбрать несколько"
      end
    end

    def value_page_links(dimension, paged)
      links = []
      links << {text: PREVIOUS_PAGE_SYMBOL, callback_data: "#{callback_prefix}:#{dimension}:#{paged.prev_page}"} if paged.prev_page
      links << {text: NEXT_PAGE_SYMBOL, callback_data: "#{callback_prefix}:#{dimension}:#{paged.next_page}"} if paged.next_page
      links
    end

    def show_feats_button(text)
      {text: text, callback_data: "#{FeatSearch::PAGE_PREFIX}:1"}
    end

    def display_filters
      DisplayFilters.call(state.to_h)
    end

    def found_count
      @found_count ||= ApplyFilters.call(scope: ::Feat.published, filters: state.to_h).count
    end

    def known_dimension?(dimension)
      DIMENSIONS.key?(dimension.to_s)
    end

    def state
      @state ||= State.new(session)
    end

    def callback_prefix
      "feat_filters"
    end
  end
end
