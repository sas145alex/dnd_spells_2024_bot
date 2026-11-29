class TelegramController < BaseTelegramController
  SKIP_ACTIVITY_ACTIONS = %i[
    go_back_callback_query
  ]

  after_action :track_user_activity, except: SKIP_ACTIVITY_ACTIONS
  after_action :track_chat_activity, except: SKIP_ACTIVITY_ACTIONS

  after_action :remember_history!, except: %i[
    start!
    about!
    my_chat_member
    search!
    s!
    search_en_callback_query
    search_callback_query
    search_page_callback_query
    spell!
    spell_callback_query
    go_back_callback_query
    pick_mention_callback_query
    all_spells_filters_callback_query
    all_spells_set_filters_callback_query
    r!
    roll!
    roll_callback_query
    search_filters_callback_query
    fav_callback_query
    feat_legend_callback_query
    feat_filters_callback_query
    feat_filter_set_callback_query
    feat_filter_clear_callback_query
  ]

  def start!(*_args)
    answer_params = BotCommands::Start.call
    respond_with :message, answer_params
  end

  def search!(*_args)
    answer_messages = BotCommands::GlobalSearch.call(payload: payload, user: current_user)
    process_answer_messages(answer_messages)
  end
  alias_method :s!, :search!

  def search_en_callback_query(record_gid = nil, *_args)
    answer_messages = BotCommands::GlobalSearch.call(
      payload: payload,
      record_gid: record_gid,
      user: current_user,
      locale: :en
    )
    process_answer_messages(answer_messages)
  end

  def search_callback_query(record_gid = nil, *_args)
    answer_messages = BotCommands::GlobalSearch.call(payload: payload, record_gid: record_gid, user: current_user)
    process_answer_messages(answer_messages)
  end

  def search_page_callback_query(page = nil, *_args)
    answer_messages = BotCommands::GlobalSearch.call(payload: payload, page: page, user: current_user)
    process_answer_messages(answer_messages)
  end

  def search_filters_callback_query(selected_klass = nil, *_args)
    answer_messages = BotCommands::GlobalSearch::Filters.call(user: current_user, selected_klass: selected_klass)
    process_answer_messages(answer_messages)
  end

  # @deprecated
  def spell!(*_args)
    save_context("spell!") unless message_from_chat?

    answer_params = BotCommands::SpellSearch.call(payload: payload, search_mode_activated: !message_from_chat?, user: current_user)
    respond_with :message, answer_params
  end

  # @deprecated
  def spell_callback_query(spell_gid = nil, *_args)
    answer_params = BotCommands::SpellSearch.call(payload: payload, spell_gid: spell_gid, user: current_user)
    respond_with :message, answer_params
    Telegram::SpellMetricsJob.perform_later(spell_gid: spell_gid.to_s)
  end

  def about!(*_args)
    answer_params = BotCommands::About.call
    respond_with :message, answer_params
  end

  def feedback!(*_args)
    if BotCommands::Feedback.payload_can_be_accepted?(payload)
      reply_with :message, text: "Спасибо за обратную связь!"
      BotCommands::Feedback.process(payload)
    else
      save_context("feedback!")

      command_record = BotCommand.feedback.decorate
      text = command_record.description_for_telegram
      respond_with :message, text: text
    end
  end

  def wild_magic!(input_value = nil, *_args)
    answer_params = BotCommands::WildMagicSearch.call(input_value: input_value)
    respond_with :message, answer_params
  end

  def roll!(*args)
    input_value = args.join(" ")
    answer_messages = BotCommands::Roll.call(input_value: input_value, manual_input: true)
    process_answer_messages(answer_messages)
  end
  alias_method :r!, :roll!

  def error!(*args)
    BotCommands::Error.call(user: current_user, input_value: args.join(" "))
  end

  def roll_callback_query(input_value = nil, *_args)
    answer_messages = BotCommands::Roll.call(input_value: input_value)
    process_answer_messages(answer_messages)
  end

  def sections!(*_args)
    @history_action_name = "sections_callback_query"
    answer_messages = BotCommands::Sections.call(input_value: nil, user: current_user)
    process_answer_messages(answer_messages)
  end

  def sections_callback_query(*_args)
    answer_messages = BotCommands::Sections.call(input_value: nil, response_type: :edit, user: current_user)
    process_answer_messages(answer_messages)
  end

  def favorites!(*_args)
    @history_action_name = "favorites_callback_query"
    answer_messages = BotCommands::FavoritesList.call(input_value: nil, user: current_user, response_type: :message)
    process_answer_messages(answer_messages)
  end
  alias_method :fav!, :favorites!

  def favorites_callback_query(input_value = nil, *_args)
    answer_messages = BotCommands::FavoritesList.call(input_value: input_value, user: current_user)
    process_answer_messages(answer_messages)
  end

  def favorites_page_callback_query(page = nil, *_args)
    answer_messages = BotCommands::FavoritesList.call(input_value: nil, page: page, user: current_user)
    process_answer_messages(answer_messages)
  end

  def fav_callback_query(gid = nil, *_args)
    result = BotCommands::FavoritesToggle.call(
      user: current_user,
      gid: gid,
      inline_keyboard: payload.dig("message", "reply_markup", "inline_keyboard")
    )
    answer_callback_query(result[:toast])
    return if result[:inline_keyboard].blank?

    edit_message :reply_markup, reply_markup: {inline_keyboard: result[:inline_keyboard]}
  end

  def roll_page_callback_query(page = nil, *_args)
    answer_messages = BotCommands::Roll.call(input_value: nil, page: page.to_i)
    process_answer_messages(answer_messages)
  end

  def feat_callback_query(input_value = nil, *_args)
    answer_messages = BotCommands::FeatSearch.call(input_value: input_value, session: session, user: current_user)
    process_answer_messages(answer_messages)
  end

  def feat_page_callback_query(page = nil, *_args)
    answer_messages = BotCommands::FeatSearch.call(page: page, session: session, user: current_user)
    process_answer_messages(answer_messages)
  end

  # Go Back must not replay the reset (the user may have picked filters again since), so it is
  # remembered as the plain list page it lands on.
  def feat_reset_callback_query(*_args)
    @history_action_name = "feat_page_callback_query"
    answer_messages = BotCommands::FeatSearch.call(reset_filters: true, session: session, user: current_user)
    process_answer_messages(answer_messages)
  end

  def feat_legend_callback_query(page = nil, *_args)
    answer_messages = BotCommands::FeatLegend.call(page: page)
    process_answer_messages(answer_messages)
  end

  def feat_filters_callback_query(input_value = nil, *_args)
    answer_messages = BotCommands::FeatFilters.call(input_value: input_value, session: session)
    process_answer_messages(answer_messages)
  end

  def feat_filter_set_callback_query(input_value = nil, *_args)
    answer_messages = BotCommands::FeatFilters.call(input_value: input_value, session: session, step: :toggle)
    process_answer_messages(answer_messages)
  end

  def feat_filter_clear_callback_query(input_value = nil, *_args)
    answer_messages = BotCommands::FeatFilters.call(input_value: input_value, session: session, step: :clear)
    process_answer_messages(answer_messages)
  end

  def class_callback_query(input_value = nil, *_args)
    answer_params = BotCommands::CharacterKlassSearch.call(input_value: input_value, user: current_user)
    edit_message :text, answer_params
  end

  def subclass_callback_query(subklass_gid = nil, *_args)
    answer_params = BotCommands::CharacterKlassSearch.call(subklass_gid: subklass_gid, user: current_user)
    edit_message :text, answer_params
  end

  def abilities_callback_query(input_value = nil, *_args)
    answer_params = BotCommands::CharacterKlassAbilitiesSearch.call(input_value: input_value, user: current_user)
    edit_message :text, answer_params
  end

  def invocations_callback_query(input_value = nil, *_args)
    answer_params = BotCommands::InvocationsSearch.call(input_value: input_value, user: current_user)
    edit_message :text, answer_params
  end

  def psionic_powers_callback_query(input_value = nil, *_args)
    answer_params = BotCommands::PsionicPowersSearch.call(input_value: input_value, user: current_user)
    edit_message :text, answer_params
  end

  def plans_callback_query(input_value = nil, *_args)
    answer_params = BotCommands::PlansSearch.call(input_value: input_value, user: current_user)
    edit_message :text, answer_params
  end

  def arcane_shots_callback_query(input_value = nil, *_args)
    answer_params = BotCommands::ArcaneShotsSearch.call(input_value: input_value, user: current_user)
    edit_message :text, answer_params
  end

  def metamagics_callback_query(input_value = nil, *_args)
    answer_params = BotCommands::MetamagicsSearch.call(input_value: input_value, user: current_user)
    edit_message :text, answer_params
  end

  def maneuvers_callback_query(input_value = nil, *_args)
    answer_params = BotCommands::ManeuversSearch.call(input_value: input_value, user: current_user)
    edit_message :text, answer_params
  end

  def origin_callback_query(input_value = nil, *_args)
    answer_params = BotCommands::OriginSearch.call(input_value: input_value, user: current_user)
    edit_message :text, answer_params
  end

  def glossary_callback_query(input_value = nil, *_args)
    answer_params = BotCommands::GlossarySearch.call(input_value: input_value, user: current_user)
    edit_message :text, answer_params
  end

  def tool_callback_query(input_value = nil, *_args)
    answer_params = BotCommands::ToolSearch.call(input_value: input_value, user: current_user)
    edit_message :text, answer_params
  end

  def equipment_callback_query(input_value = nil, *_args)
    answer_params = BotCommands::EquipmentSearch.call(input_value: input_value, user: current_user)
    edit_message :text, answer_params
  end

  def bastion_callback_query(input_value = nil, *_args)
    answer_params = BotCommands::BastionSearch.call(input_value: input_value, user: current_user)
    edit_message :text, answer_params
  end

  def species_callback_query(input_value = nil, *_args)
    answer_params = BotCommands::SpeciesSearch.call(input_value: input_value, user: current_user)
    edit_message :text, answer_params
  end

  def all_spells_callback_query(input_value = nil, *_args)
    answer_messages = BotCommands::AllSpells.call(input_value: input_value, session: session, user: current_user)
    process_answer_messages(answer_messages)
  end

  def all_spells_page_callback_query(page = nil, *_args)
    answer_messages = BotCommands::AllSpells.call(input_value: nil, page: page.to_i, session: session, user: current_user)
    process_answer_messages(answer_messages)
  end

  def all_spells_filters_callback_query(input_value = nil, *_args)
    answer_messages = BotCommands::AllSpellsFilters.call(input_value: input_value, session: session)
    process_answer_messages(answer_messages)
  end

  def all_spells_set_filters_callback_query(input_value = nil, *_args)
    answer_messages = BotCommands::AllSpellsFilters.call(input_value: input_value, session: session, step: :set_filter)
    process_answer_messages(answer_messages)
  end

  def prefill_klass_spells_callback_query(input_value = nil, *_args)
    answer_messages = BotCommands::AllSpells::PrefillKlass.call(input_value: input_value, session: session)
    process_answer_messages(answer_messages)
  end

  def go_back_callback_query(_step = nil, *_args)
    history_item = pop_history_item!
    if history_item.present?
      send(history_item[:action], history_item[:input_value])
    else
      text = <<~HTML.chomp
        Не найден последний ответ от сервера. Скорее всего твоя сессия истекла. Доступные команды можешь найти в меню слева внизу, а также отправив команду /about
      HTML
      respond_with :message, text: text, reply_markup: {}
    end
  end

  def pick_mention_callback_query(*args)
    mention = Mention.find(args[0].to_i)
    answer = Presenters::LeafCard.call(
      object: mention.another_mentionable,
      user: current_user,
      back_button: false
    )
    respond_with :message, answer
  end
end
