module BotCommands
  class BaseCommand < ApplicationOperation
    PREVIOUS_PAGE_SYMBOL = "⬅️".freeze
    NEXT_PAGE_SYMBOL = "➡️".freeze
    FILTERS_PAGE_SYMBOL = BotIcons::FILTERS
    SEARCH_BY_CHARACTERISTIC_SUBCOMMAND = {text: "Поиск по хар-ке", value: "search_by_characteristic"}.freeze

    private

    # Every command that renders a card is handed the current user (Presenters::LeafCard needs it
    # for the favorite button), so the reader belongs to the shared contract.
    attr_reader :user

    def favorites_policy
      @favorites_policy ||= ::Favorites::Policy.new(user)
    end

    def invalid_input
      {
        text: "Невалидный ввод",
        reply_markup: {},
        parse_mode: parse_mode
      }
    end

    def go_back_button
      Presenters::LeafCard::GO_BACK_BUTTON
    end

    def sections_button
      {text: "Ко всем разделам", callback_data: "sections:"}
    end

    # Kaminari's prev_page/next_page are nil past either end, including an empty result (where
    # last_page? is false and would offer a bogus "next"). `compact:` drops the words for screens
    # with narrow, multi-column keyboards.
    def links_to_pages(paged_scope, page_prefix = "#{callback_prefix}_page", compact: false)
      links = []
      if paged_scope.prev_page
        text = compact ? PREVIOUS_PAGE_SYMBOL : "#{PREVIOUS_PAGE_SYMBOL} Предыдущая страница"
        links << {text: text, callback_data: "#{page_prefix}:#{paged_scope.prev_page}"}
      end
      if paged_scope.next_page
        text = compact ? NEXT_PAGE_SYMBOL : "Следующая страница #{NEXT_PAGE_SYMBOL}"
        links << {text: text, callback_data: "#{page_prefix}:#{paged_scope.next_page}"}
      end
      links
    end

    def append_page_links(inline_keyboard, paged_scope, ...)
      page_links = links_to_pages(paged_scope, ...)
      inline_keyboard.append(page_links) if page_links.any?
    end

    # A page past the end (the list shrank since the page was shown, then "Назад") snaps to the
    # last page instead of rendering an empty one.
    def paginate_clamped(scope, page, per_page)
      paged = scope.page(page).per(per_page)
      return paged unless paged.out_of_range? && paged.total_pages.positive?

      scope.page(paged.total_pages).per(per_page)
    end

    # `mark_favorites: false` is for screens where every row is a favorite anyway (the favorites
    # list itself) — Favorites::Marks is lazy, so it costs no query there.
    def keyboard_options(variants, forced_callback_prefix: nil, title_method: :title, mark_favorites: true)
      prefix = forced_callback_prefix || callback_prefix
      marks = ::Favorites::Marks.for(variants, user)
      variants.map do |variant|
        title = variant.public_send(title_method)
        {
          text: mark_favorites ? marks.label(variant, title) : title,
          callback_data: "#{prefix}:#{variant.to_global_id}"
        }
      end
    end

    def callback_prefix
      raise NotImplementedError
    end

    def search_by_characteristic_subcommand
      {
        text: SEARCH_BY_CHARACTERISTIC_SUBCOMMAND[:text],
        callback_data: "#{callback_prefix}:#{SEARCH_BY_CHARACTERISTIC_SUBCOMMAND[:value]}"
      }
    end

    def characteristic_search_selected?
      input_value == SEARCH_BY_CHARACTERISTIC_SUBCOMMAND[:value]
    end

    def selected_object
      @selected_object ||= GlobalID::Locator.locate(gid_value)&.decorate
    rescue ActiveRecord::RecordNotFound
      nil
    end

    def gid_value
      input_value
    end

    def parse_mode
      "HTML"
    end

    def locale
      "ru"
    end
  end
end
