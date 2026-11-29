# CLAUDE.md

Guidance for Claude Code (claude.ai/code) when working in this repository.

This is a **Rails 8 Telegram bot — a D&D 5e (2024) reference**, with an ActiveAdmin backend for
managing content. Bot replies are in Russian; D&D terms are bilingual (RU title + EN `original_title`).

## Tech stack

| Concern | Choice |
| --- | --- |
| Language / framework | Ruby **4.0.10** (`.ruby-version`), Rails **8.1.4** |
| Database | PostgreSQL 18 (prod `postgres:18` accessory; local dev 18) |
| Solid stack | `solid_cache`, `solid_queue`, `solid_cable` — **all on the primary Postgres DB** (`config/database.yml`) |
| Bot | `telegram-bot` (telegram-bot-rb) |
| Search | `pg_search` (Postgres full-text, `russian` dictionary) |
| View formatting | `draper` decorators + `redcarpet` Markdown (`lib/format_changer.rb`) |
| Admin | `activeadmin` + `activeadmin_addons` + `activeadmin_simplemde` |
| Auth (admin) | `devise` |
| Outbound integrations | `httparty` → Discord (feedback), `cloudinary` (images) |
| Errors / sessions | `sentry-ruby`; Telegram session store = **`solid_cache_store`** (`config/application.rb`) |
| i18n | default locale `:ru` (available `:ru`, `:en`) |

## Commands

```bash
make setup      # bundle, cp --update=none .env.test .env, rails db:create db:migrate db:seed
make web        # bin/dev — Puma dev server on :3000
make bot        # bin/rails telegram:bot:poller — DEV-ONLY polling (prod uses webhook, see Deployment)
make jobs       # bin/jobs — SolidQueue worker for background jobs
make test       # bundle exec rspec — full suite
bundle exec rspec spec/path/to/file_spec.rb   # single spec file
```

### Linting

- **Single linter: RuboCop** with the `rubocop-rails-omakase` preset (`.rubocop.yml`), plus the
  `rubocop-rails` / `rubocop-performance` cops it enables. Run `bin/rubocop` to check, `bin/rubocop -A`
  to autocorrect.
- The same RuboCop runs everywhere: the lefthook pre-commit hook autocorrects staged files
  (`bin/rubocop -A --force-exclusion {staged_files}`, `lefthook.yml`), and CI runs `bin/rubocop -f github`.
  No StandardRB.

### CI

`.github/workflows/ci.yml` runs on every PR and push to `main`; its jobs run in parallel:

- `lint` — RuboCop + `bundle exec i18n-tasks missing -t diff`: every locale key must exist in **both**
  `ru` and `en` (config `config/i18n-tasks.yml`; one run checks both directions). Run it locally after
  touching `config/locales/`.
- `scan_ruby` — Brakeman.
- `test` — `bin/rails db:test:prepare && bundle exec rspec` on `postgres:18`. A fresh runner has no
  SimpleCov baseline, so the coverage ratchet only bites on local full runs.
- `consistency` — `bin/rails zeitwerk:check` + `db/schema.rb` is up to date. On an empty DB `db:migrate`
  loads `schema.rb` and runs only newer migrations, so this catches a migration committed without its
  schema dump — **not** an old migration that no longer replays from zero.
- `docker` — builds the production image (no push; Buildx layer cache in GitHub Actions).

A new push to a PR cancels its outdated run; `main` runs are never cancelled. Dependabot
(`.github/dependabot.yml`) checks gems and actions every two months (cron, 1st of odd months).

### Commit conventions

- Keep commit messages **short** — a concise one-line summary of the change.
- **Do not** mention Claude, Claude Code, or any other AI agent in commit messages, and **do not** add
  `Co-Authored-By` / "Generated with" trailers for AI tools.
- Preferred merge style is **squash + fast-forward** (`--squash` then a fast-forward merge) — keep
  history linear, no merge commits.

### Comments

- **Do not** comment self-explanatory code — prefer clear names over narration of *what* the code does.
- Reserve comments for things the code can't express: documenting an enum's states/semantics, or
  explaining *why* a non-obvious decision or workaround exists (the reasoning, not the mechanics).

### Plans

- Plans are drafted in `/plan` mode (an ephemeral plan file). **Once a plan is confirmed, ask the user
  whether to save a copy to `docs/PLAN_<plan_name>.md`** and, if yes, write the approved plan there
  verbatim (e.g. `docs/PLAN_DB_DUMP_SETUP.md`). Note `docs/` is gitignored (see Gotchas), so these
  copies are local-only — not committed.

### Migrations

- Prefer **fewer migration files**. Combine related schema operations into a single migration rather
  than splitting them across files — e.g. fold a new table's `searchable_title` column into its
  `create_table` instead of adding a follow-up migration.

## Request flow

Telegram updates arrive via webhook at `telegram_webhook TelegramController` (`config/routes.rb`).
In dev, use `make bot` for polling instead.

`BaseTelegramController` (`< Telegram::Bot::UpdatesController`) handles dispatch, the session, the
history stack, and current-user resolution. `TelegramController` defines every bot command (one
action per command / callback query).

A bot command action follows this shape:
1. The action calls a `BotCommands::*` operation, e.g. `BotCommands::GlobalSearch.call(...)`.
2. The operation returns an **array of message hashes**: `[{type: :message | :edit | :reply, answer: {...}}]`.
3. `AnswerProcessor#process_answer_messages` dispatches each hash to the right Telegram method
   (`:edit`→`edit_message`, `:reply`→`reply_with`, else→`respond_with`), with a `sleep(0.1)` between sends.

### Session & history

`BaseTelegramController` keeps a `history_stack` (max 30 entries) in the session, which is backed by
**solid_cache** (`config.telegram_updates_controller.session_store = :solid_cache_store`) — *not* Redis.
`remember_history!` (after-action) records the current action + input; `go_back_callback_query`
replays the previous state. Actions that must not be remembered are explicitly excluded.
`@history_action_name` overrides which action Go Back replays: root commands set their *callback*
twin (see `sections!` / `favorites!`) so the replay edits the message in place instead of sending a
new one. Such a redirected state is recorded with a **blank input** — the twin renders the top
screen and would read the command's own `"/command"` text as a GlobalID.
`current_user` finds-or-creates a `TelegramUser` by `payload["from"]["id"]`.
`my_chat_member` updates routes to `TelegramChat::MemberChangeProcessor`.

## BotCommands & ApplicationOperation

`ApplicationOperation` (`app/models/application_operation.rb`) is a 5-line PORO — `self.call(...)` does
`new(...).call`. No dry-transaction / interactor. `BotCommands::*` and many other ops
(`Mention::*`, `MessageDistribution::Enqueue`, `TelegramChat::MemberChangeProcessor`, `Presenters::*`,
`Importers::*`) inherit it.

When an operation or model uses `ActiveModel::Validations`, name the methods registered with
`validate` with a **`check_`** or **`ensure_`** prefix (e.g. `validate :check_audience_present` in
`MessageDistribution::Enqueue`).

All bot commands live in `app/models/bot_commands/` and inherit `BaseCommand < ApplicationOperation`.
`BaseCommand` (`base_command.rb`) provides shared helpers:
- `keyboard_options(variants, forced_callback_prefix: nil, title_method: :title, mark_favorites: true)` →
  `[{text:, callback_data: "<prefix>:<global_id>"}]`. Callback data convention is **`prefix:global_id`**.
  Rows already in the user's favorites are prefixed with `Favorites::Marks::SYMBOL` (one query per
  screen, keyed by GlobalID so PORO rows work too); pass `mark_favorites: false` where every row is a
  favorite anyway (`FavoritesList`). Build **every** record list through this helper so it gets marked.
- `links_to_pages(paged_scope, page_prefix = "<callback_prefix>_page", compact: false)` → the prev/next
  page row for a Kaminari-paged screen (mention buttons come from `Presenters::MentionButtons.for`
  instead); `append_page_links(keyboard, paged_scope, ...)` appends it only when non-empty, and
  `paginate_clamped(scope, page, per_page)` snaps a page past the end to the last one.
- `sections_button` → the "Ко всем разделам" button.
- `go_back_button` → `Presenters::LeafCard::GO_BACK_BUTTON`, the one definition of the "Назад" button.
- `selected_object` → `GlobalID::Locator.locate(gid_value)&.decorate` (already decorated).
- `user` → the current `TelegramUser`, threaded in by every command that renders a card.
- `callback_prefix` **raises `NotImplementedError`** — every subclass must override it.
- `parse_mode` → `"HTML"`, `locale` → `"ru"`.

Filters/state for some commands (e.g. `AllSpells`) are kept in the Rails session, not the DB.

**Session filters with multi-select** (`BotCommands::FeatSearch` + `BotCommands::FeatFilters`, the
pattern for a section that outgrows a menu): one paged list of every record, narrowed by filters kept
in the session under a string key. `FeatFilters::State` owns that key — each dimension is an array of
strings (values ORed, dimensions ANDed; a single-value dimension keeps at most one), it **sanitizes on
read** (unknown dimensions, foreign keys and ids that no longer exist are dropped via
`where(id:).pluck(:id)`, never `find`), and `save!` reassigns the whole value or deletes the key when
empty. `ApplyFilters` builds the scope (has-many dimensions through a `select(:resource_id)` subquery,
not a JOIN, so rows and counts don't duplicate), `DisplayFilters` renders the summary (HTML-escaped).
Ticking a value redraws the same values screen (`feat_filter_set:<dim>:<vpage>:<value>`). The filter,
legend and toggle callbacks are **not** remembered in the history (they leave through direct buttons);
the reset is remembered as the plain list page via `@history_action_name`. Old callback data the
section no longer understands falls back to the list instead of an error.

## Content models & concerns

Content models (Spell, Feat, Creature, GlossaryItem, CharacterKlass, Race/Species, Equipment,
MagicItem, Tool, Origin, Invocation, Metamagic, Maneuver, PsionicPower, ArcaneShot, Plan, WildMagic,
…) share these concerns (`app/models/concerns/`):

- **`Multisearchable`** — `pg_search` indexing. `multisearchable against: [:searchable_title]` with
  `tsearch: {dictionary: "russian"}`; `searchable_title` is rebuilt `before_validation`.
  `Multisearchable.format` normalizes text (`downcase`, strip, collapse whitespace, **`ё→е`**).
  `Multisearchable.search` unions a full-text (`tsearch`) query with a `LIKE` fallback over
  `PgSearch::Document`, ordering Spell results first.
- **`Publishable`** — records are visible to the bot only when `published_at` is set. Use scope `.published`.
- **`Mentionable`** — polymorphic cross-references between content types via `Mention` records.
- **`Segmentable`** — links a resource to characteristics via `Segment` (used by Feat).
- **`WhoDidItable`** — `created_by` / `updated_by` (AdminUser).

**Feat taxonomy.** A feat has a `feat_type` (required), an optional `source`, `feat_group` and
`min_level`, and `requirement_kinds` (`string[]`, values in `Feat::REQUIREMENT_KINDS`). `Source` is a
product line marked by one icon (shared reference table, wired to feats only so far); the icon is
rendered from `source` by `FeatDecorator` and stripped from the title by a `before_validation`
(prepended so `searchable_title` is built without it). Icons compare without U+FE0F. The icons the bot
puts on buttons live in the `BotIcons` registry; a source icon may not repeat one shown on the feat
list (`BotIcons::FEAT_LIST`). Markup tasks: `feats:prefill` (fills empty source/level/requirements
from the title icon and the description header, `Feat::HeaderParser`; the type only with
`OVERWRITE=1`) and `feats:strip_source_icons` — both dry-run by default, `APPLY=1` writes (on a deployed
host pass it inside `sh -c '…'`: `kamal app exec --reuse` runs without a shell).

After bulk content edits, rebuild the search index with `bin/rails search:reindex` (on a deployed
host: `bin/kamal app exec --reuse "bin/rails search:reindex"`), or `Multisearchable.reindex!` from a
console. It runs `regenerate_all_searchable_columns!` (rebuilds `searchable_title`) and then
`regenerate_all_multisearchables!` (rebuilds the pg_search documents) — calling only one leaves the
index stale.

## Decorators

Each content model has a `*Decorator < ApplicationDecorator` (Draper). Decorators provide
`description_for_telegram` (Markdown→HTML via `FormatChanger`, `lib/format_changer.rb`), `title`,
`global_search_title`, and `parse_mode_for_telegram`. **Always `.decorate` before sending to Telegram.**

## Card rendering (Presenters::LeafCard)

Every leaf/detail "card" (the screen showing one record's description) is rendered by
`Presenters::LeafCard.call(object:, user:, ...)` — **not** hand-built. It centralizes the shared
keyboard so every card looks the same: the favorite toggle, the RU/EN locale toggle, mention rows,
and the "Назад" button. Options: `text:` (override the default decorated description), `back_button:`,
`locale_toggle:`, `mention_columns:`. When a card needs extra navigation buttons, pass them as
`extra_rows:` (inserted between the mention rows and "Назад") instead of hand-building the keyboard —
see `character_klass_search.rb`, whose subclass card has extra tiers. Mention buttons come from the
shared `Presenters::MentionButtons.for` (which preloads `another_mentionable` to avoid an N+1).
Because `Favoritable` is folded into `Multisearchable`, routing a card through `LeafCard` is what
makes it favoritable in the UI.

Favorites are available to **every** Telegram user. `Favorites::Policy` is the only place that
decides: admins keep an unlimited list, everyone else is capped at `Favorites::Policy::FREE_LIMIT`
(20) cards. The cap is enforced on the **add** path in `BotCommands::FavoritesToggle` only —
removal always works, so a user who is over the cap can still prune their list.

## Background jobs

Jobs are SolidQueue-backed (`app/jobs/`). `ApplicationJob` retries `StandardError` twice (5s wait).
- `BotRequestJob` (includes `Telegram::Bot::Async::Job`) — async outbound Telegram sends.
  **Async only in production** (`config/initializers/telegram.rb`); synchronous in dev/test. Rescues
  `Forbidden`/`NotFound` (marks receiver unavailable) and ignores "message thread not found" /
  "message is not modified".
- `Telegram::{User,Chat,Spell}MetricsJob` — activity / popularity counters, fired after bot responses.
- `Feedback::NotificationJob` — forwards feedback to the Discord webhook (`ADVICE_WEBHOOK`).
- `MessageDistribution::DeliveryJob` — runs a mass broadcast (built by `MessageDistribution::Enqueue`;
  one distribution = one send). Resumable (only ever processes `pending` rows), throttled, and
  **serialized to one broadcast at a time** via SolidQueue `limits_concurrency` (Telegram's ~30 msg/sec
  global cap). Records a per-recipient `MessageDelivery` (`status` + `error_reason`); the audience is
  segmented by `MessageDistribution::Audience`.

## Admin

ActiveAdmin is at `/admin` (Devise login). Content is managed here and made bot-visible by setting
`published_at`. After bulk edits, regenerate the search index (see *Content models & concerns*).
SimpleMDE is wired for Markdown `description` fields.

## Testing

RSpec + FactoryBot, test-prof (`let_it_be`), WebMock, Timecop. Spec layout mirrors `app/`
(`spec/models/`, `spec/decorators/`, `spec/jobs/`, `spec/requests/`).

**Spec style** (see `spec/models/bot_commands/wild_magic_search_spec.rb`): each `describe`/`context`
defines its own `subject` directive, and each example varies behaviour by overriding a `let` that
feeds the subject's arguments — **not** by inlining literal arguments inside the `it` block. Put a
default `let` at the top, override it per context/example, and prefer `it { is_expected.to ... }`.
Reusable concern behaviour goes in `spec/support/shared_examples/` (e.g. `it_behaves_like
"publishable", :spell`).

- Seed data is loaded once before the suite: `rails_helper` runs `before(:suite) { Rails.application.load_seed }`.
  **But content seeders are `Rails.env.development?`-guarded** (see *Seeds & data import*), so under
  `test` only the unconditional seeds (admin users, bot commands) load — specs build their own content
  with FactoryBot, not from seeds.
- DatabaseCleaner uses the `:transaction` strategy (one `:truncation` before the suite).
- **Testing a command:** call `BotCommands::Foo.call(...)` and assert the returned answer hash/array
  (text, `reply_markup`, `parse_mode`), using `.decorate.description_for_telegram` for expected text.
- **Testing outbound sends:** mock the client — `allow(Telegram.bot).to receive(:send_message)` — then
  assert `have_received(...)`. Discord HTTP is stubbed via WebMock (`require "webmock_helper"`).
- Request specs use Devise `sign_in(admin)` and the `json_body` helper (`spec/support/api_helpers.rb`).
- **One request spec file per controller action / scenario** — not one file covering many pages.
  Admin specs live at `spec/requests/admin/<resource>/<action_or_scenario>_spec.rb`, described by the
  route (`RSpec.describe "GET /admin/spells"`), e.g. `spells/index_spec.rb`,
  `mentions/options_for_select_spec.rb`, `message_distributions/sending_spec.rb`.
- **Every admin index page has an `index_spec.rb`** that creates a record and asserts the page renders
  with `200` — it catches ActiveAdmin/Ransack breakage after gem bumps (e.g. a default association
  filter the model doesn't allowlist in `ransackable_associations`). Add one when registering a new
  admin resource.
- **Coverage (SimpleCov):** running specs writes an HTML report to `tmp/coverage/index.html` and prints the
  line/branch % at the end of the run. SimpleCov only counts files exercised by the specs that
  **actually ran**, so the report is accurate **only after the full suite** (`bundle exec rspec`) —
  running a single spec file reports misleading, partial coverage.

## Seeds & data import

`db/seeds.rb` loads each seeder in `db/seeds/seeders/*.rb`. Bulk D&D content is imported from CSVs in
`db/seeds/data/` via `Importers::*`. Search columns are regenerated at the end of seeding in local envs.
Content seeders guard on `Rails.env.development? && Model.count == 0` (idempotent, dev-only).

## Adding a new content entity (+ a `/sections` section)

This is a repeatable recipe — `Bastion` is a complete worked example; mirror the simplest existing
model (`Maneuver`) and wire it in:

1. **Migration** (one file) — `create_<table>` with `title`, `original_title`, `description`,
   (`original_description` if bilingual), enum/`category` columns, `published_at`,
   `created_by`/`updated_by` refs, and **`searchable_title` (`null: false, default: ""`) folded in**
   (the `Multisearchable` callback fills it but does *not* create the column).
2. **Model** `app/models/<name>.rb` — `include Multisearchable, Publishable, Mentionable,
   WhoDidItable`; declare `enum`s; `scope :ordered`; strip callbacks.
3. **Decorator** `app/decorators/<name>_decorator.rb` — usually near-empty;
   `description_for_telegram` / `global_search_title` come from `ApplicationDecorator`.
4. **Locales** `config/locales/models/<name>/{ru,en}.yml` — `activerecord.models.<name>` (needed for
   the search-filters list) + enum translations under the **pluralized** enum key (e.g.
   `attributes.<name>.categories`); `human_enum_names(:category)` reads these. Keep both files'
   keys identical — CI's `i18n-tasks` check fails otherwise.
5. **Admin** `app/admin/<name>s.rb` — copy an existing one (e.g. `maneuvers.rb`), add the new columns
   to index/show/form/filters/`permit_params`.
6. **Bot command** `app/models/bot_commands/<name>_search.rb < BaseCommand` — multi-level navigation
   lives in **one** command, dispatched on `input_value` (blank → top groups; an enum key/token → a
   sub-list; a GlobalID → the card). See `EquipmentSearch`. Build list/menu buttons with
   `keyboard_options` and end those screens with `go_back_button`; render the **leaf card** via
   `Presenters::LeafCard.call` (see *Card rendering*) so it gets the favorite button, locale toggle,
   mentions and Назад for free. Override `callback_prefix`. Extra menu tiers that don't map to a column
   can be **hardcoded pseudo-layers** (string tokens kept distinct from enum keys).
7. **Wire `/sections`** — add `"<prefix>" => "Label"` to `BotCommands::Sections::AVAILABLE_SECTIONS`
   **and** define `<prefix>_callback_query` in `TelegramController` (the gem routes `"<prefix>:…"`
   callbacks there by prefix — no other registration). Update `sections_spec.rb`.
8. **Seeds** — `Importers::Import<Name>s` (CSV → `create!`), `db/seeds/data/<name>s.csv`,
   `db/seeds/seeders/<name>s.rb`, and a `load` line in `db/seeds.rb`.
9. **Specs + factory** — `spec/factories/<name>s.rb` (with traits), model spec (`it_behaves_like` the
   concern shared examples + validations), bot-command spec (one context per nav state), decorator spec,
   and the admin `spec/requests/admin/<name>s/index_spec.rb` (page renders `200` with a record).

A new `Multisearchable` model **auto-joins** full-text search, `/search`, and the search-filters UI
(both driven by `Multisearchable.used_klasses`) — no manual registration beyond step 4's
`model_name.human`.

## Adding an interactive callback (toggles, in-place edits)

Callbacks route by prefix: `"<prefix>:<rest>"` → `<prefix>_callback_query(rest)`. The gem splits
with `split(':', 2)`, so a GlobalID (full of colons) arrives intact as the single arg.

- **In-place keyboard edits and toasts bypass the answer-hash protocol.** `AnswerProcessor` only
  handles `:edit`(text) / `:reply` / `respond_with`; to flip just the keyboard call
  `edit_message :reply_markup, reply_markup: {...}` directly in the action, and for a popup call
  `answer_callback_query(text)`. See `fav_callback_query` + `BotCommands::FavoritesToggle`, which
  rebuild the card's keyboard from the callback payload's own `inline_keyboard` (string-keyed JSON)
  so the toggle needn't know how the card was originally rendered.
- **State-mutating callbacks MUST be listed in `remember_history!`'s `except:`** — otherwise "Назад"
  replays the mutation (e.g. toggles the favorite back). `fav_callback_query` is excluded for this
  reason; navigation callbacks (list/card screens) stay remembered so Go Back walks the stack.

## Deployment & environment

Deployed via Docker (`Dockerfile`, served through Thruster / `bin/thrust`) + **Kamal** (`kamal deploy`).
Production runs in **webhook** mode, not polling:

```bash
bundle exec rails telegram:bot:set_webhook RAILS_ENV=production   # rerun when domain or bot token changes
bundle exec rails telegram:bot:set_commands RAILS_ENV=production  # push the slash-menu (setMyCommands)
```

The slash-menu is **versioned in code** — `Telegram::Menu::COMMANDS` (`app/models/telegram/menu.rb`),
not BotFather. Re-run `telegram:bot:set_commands` after adding or renaming a root command
(`bin/kamal app exec --reuse "bin/rails telegram:bot:set_commands"` on a deployed host).

`BOT_USE_LOCALHOST=1` points the bot at a local server for dev polling.

Required env vars (`.env`, seeded from `.env.test` by `make setup`): `BOT_TOKEN`, `BOT_NAME`,
`ADVICE_WEBHOOK` (Discord), `CLOUDINARY_URL`. Production also needs `POSTGRES_*` / `DB_HOST` / `DB_PORT`,
`RAILS_MASTER_KEY`, and optionally `SENTRY_DSN`, `JOB_CONCURRENCY`.

### Monitoring (New Relic)

Two independent NR agents, both in the EU account (`6614130`):

- **APM** — the `newrelic_rpm` gem, configured in `config/newrelic.yml` (app `dnd_handbook`, EU). Baked
  into the Docker image, so it ships with the app automatically — nothing host-specific to do.
  ⚠️ the license key is currently **hardcoded** in `config/newrelic.yml` (not a secret).
- **Infrastructure (host + Docker)** — runs as a **Kamal accessory** (`accessories.newrelic` in
  `deploy.yml`): a privileged `newrelic/infrastructure-bundle` container (`--pid host`, `/:/host:ro`,
  `docker.sock`). Boot/replace it on a host with `bin/kamal accessory boot newrelic`. License key is
  `NRIA_LICENSE_KEY` (1Password → `.kamal/secrets`). Being a Kamal accessory, it travels with the config
  to any new host — not a native apt/systemd install to redo by hand on each migration.
- `.kamal/hooks/post-deploy` records a New Relic **deployment marker** via the local `newrelic-cli`
  (profile `prod_eu_6614130_change_tracking`); it no-ops if the CLI isn't installed on the deploy machine.

### Backups (Backblaze B2)

Off-host DB backups run as the **`backup` Kamal accessory** (`accessories.backup` in `deploy.yml`) —
`nfrastack/db-backup` **5.x** (exact tag pinned; a single Go binary `dbb`). It connects to the
`dnd_handbook-db` accessory over the `kamal` network (no `docker exec`) and runs a nightly dump of
`dnd_handbook_production` → gzip → **Backblaze B2** (S3-compatible, `DB01_S3_*`), **7-day** retention
(`DB01_CLEANUP_TIME`, in minutes). The dump comes from dbb's **own Go dumper, not `pg_dump`** (the image
has no Postgres client), but it is plain SQL with `COPY`. Each dump `pgsql-<db>-<host>-full-<ts>.sql.gz`
gets a `<file>.json` sidecar (status, sizes, server version, `compressed_md5`). The post-backup hook
(`.kamal/backup/notify.sh`, wired via `DB01_POST_COMMAND`) reads `DBB_STATUS` / `DBB_NAME` /
`DBB_FILENAME` env vars, POSTs a **Discord** embed on every run (success/failure) and, if
`BACKUP_HEALTHCHECK_URL` is set, pings **healthchecks.io** as a dead-man's-switch (covers "never ran at
all", and config-validation failures that abort before the hook runs). `CHECK_NEW_VERSION: "FALSE"`
turns off the image's default daily version-check POST to nfrastack.

- Boot/replace on a host: `bin/kamal accessory boot backup` (travels with the config like New Relic —
  no host-side cron/rclone to redo per migration). Logs: `bin/kamal backup-logs`.
- On-demand run: `bin/kamal backup-now` (alias; execs `backup-now` in the **running** container via
  `--reuse`). Its output lands in the container's `/logs/dbbackup.log`, not in the kamal output.
- Restore (break-glass / verify): `bin/db-restore-local <dump.sql.gz> [db]` (into your local Postgres)
  or `bin/db-restore-remote <dump.sql.gz> [db] [ssh_host]` (onto the prod host via SSH) — `gunzip | psql`,
  checksum-verified against the `.json` sidecar when it sits next to the dump. `dbb restore` is a paid
  (Supporter) feature, so these scripts **are** the restore path. Restore into a **scratch** DB first to
  confirm a backup is good (an untested backup isn't a backup) — re-check after notable schema changes,
  since the dumper isn't `pg_dump`. A **local** restore needs your local PG ≥ the dump's server major.
- Secrets via 1Password (`DND_BOTS/DND_HANDBOOK`): `B2_KEY_ID`, `B2_APP_KEY`, `BACKUP_DISCORD_WEBHOOK`
  (+ optional `BACKUP_HEALTHCHECK_URL`); `DB01_PASS` reuses `POSTGRES_PASSWORD`. ⚠️ add the 1Password fields
  **before** referencing them in `.kamal/secrets` (else every secret-reading kamal command fails).
- Full setup walkthrough (B2 bucket, Discord webhook, healthchecks.io): `docs/PLAN_DB_DUMP_SETUP.md`.

## MCP servers

`.mcp.json` (committed) configures the Model Context Protocol servers available to Claude Code in
this repo.

- **`sentry`** — the official Sentry remote MCP (`mcp.sentry.dev`), with the URL **pinned to this
  project's org/project slug** so every tool call is scoped to *this* project only. Gives read access
  to production issues, stack traces, events, and Seer root-cause analysis. **First use is
  interactive:** run `/mcp`, pick `sentry`, complete the one-time OAuth sign-in in the browser.
  Read-only / interactive — not wired for unattended (cron/CI) runs.
- **`newrelic`** — the official New Relic remote MCP, on the **EU endpoint** (`mcp.eu.newrelic.com`, to
  match the EU account `6614130` — the US URL won't work). HTTP transport, OAuth; **first use is
  interactive:** `/mcp` → `newrelic` → one-time browser sign-in. Exposes NRQL + entity/alert tools
  (tags `data-access` / `discovery` / `alerting`), so metrics **and** logs (`FROM Log`) and traces are
  queryable for incident investigation. The server doesn't enforce read-only — sign in as a
  least-privilege (read-only) NR user. Interactive — not wired for unattended (cron/CI) runs.

## Skills

Project skills live in `.claude/skills/` (committed); `skills-lock.json` pins the installed versions
(managed via `npx skills`).

- **`sentry-fix-issues`** — a structured debug→root-cause→fix workflow for production errors. It sits
  **on top of** the `sentry` MCP (it calls those tools), so the MCP above must be connected first.
  Ask things like "find the root cause of this Sentry issue and fix it."

## Gotchas

- **`docs/` is gitignored on purpose** — everything under it (plan copies like `PLAN_*.md`, runbooks
  like `done_HOSTING_MIGRATION.md`) is local-only working notes, **not** in git history; don't `git add` it.
- A **Postgres major upgrade** (e.g. 18→19) is **not** just bumping the `db` accessory image tag:
  `postgres:N` won't start on an older major's data dir (`accessories.db` → `directories: data:…`). It
  needs a logical migration — `pg_dump` from the old major → boot the new image on an **empty** data
  dir → restore. The `backup` accessory / `bin/db-restore-*` are exactly this tooling. Runbook for the
  procedure: `docs/UPGRADING_POSTGRES.md`.
- **`postgres:18`+ changed the data-dir mount convention** (docker-library PR #1259): the volume must
  mount at **`/var/lib/postgresql`** (the image then stores the cluster in a version subdir,
  `…/18/docker`), **NOT** at `/var/lib/postgresql/data` as pre-18 images used — mounting at the old path makes the
  image refuse to start in a **restart loop**. Prod `accessories.db` is `directories: - data:/var/lib/postgresql`
  (host cluster lives in `dnd_handbook-db/data/18/docker`). This bites every future major bump too.
- The Telegram session / `history_stack` is in **solid_cache**, not Redis.
- Rebuilding search needs **both** `regenerate_all_searchable_columns!` *and*
  `regenerate_all_multisearchables!`, in that order — use `bin/rails search:reindex` /
  `Multisearchable.reindex!`, which runs the pair.
- A new `BotCommands` subclass must override `callback_prefix` or it raises `NotImplementedError`.
- Don't namespace a bot command under a module matching a top-level constant
  (`BotCommands::Favorites::List` shadows `::Favorites::Policy` — Ruby resolves `Favorites::Policy`
  to `BotCommands::Favorites::Policy` and raises `NameError`). Use flat names
  (`BotCommands::FavoritesList`) or fully-qualify with a leading `::`.
- A new table's `searchable_title` column is **yours to create** (fold it into `create_table`); the
  `Multisearchable` `before_validation` only *populates* it.
- `DISTINCT … pluck` on a `Multisearchable` model collides with the `ordered` scope's `ORDER BY title`
  (PG: *"ORDER BY expressions must appear in select list"*) — pluck off an unordered scope.
- Multi-database app: `db:migrate:redo` (and similar) need the namespace, e.g.
  `bin/rails db:migrate:redo:primary VERSION=…`.
- `make bot` is dev-only — production delivery is webhook-based.
- **`.env.test` holds a placeholder `BOT_TOKEN`**, and dotenv loads `.env.test` *before* `.env` under
  `RAILS_ENV=test` — so any Bot API call from a test-env console (`rails c -e test`,
  `Telegram::Menu.set!`, …) hits `api.telegram.org` with an invalid token and raises
  `Telegram::Bot::NotFound` ("Not Found", HTTP 404). Run bot tasks in **development** (real dev-bot
  token in `.env`, `@dnd_spells_2024_dev_bot`) or production. Unrelated to webhook-vs-polling:
  `setMyCommands` and friends are plain API calls either way.
- Outbound Telegram sends go through `BotRequestJob` **async in production**, so `Telegram.bot.send_message`
  returns immediately and you can't observe its result/error. To send synchronously and capture the
  outcome (e.g. per-recipient delivery tracking), wrap it in `Telegram.bot.async(false) { ... }`.
- `.kamal/secrets` fetches **all** referenced secrets from the 1Password item (`DND_BOTS/DND_HANDBOOK`)
  in one `kamal secrets fetch`. Adding a name there (e.g. `NRIA_LICENSE_KEY`) requires that field to
  exist in the item, or **every** secret-reading kamal command (including `deploy`) fails — add the
  1Password field first.
- Kamal **hooks run on the deploy machine, not the servers**: `.kamal/hooks/docker-setup` SSHes into the
  host to do remote setup, and `post-deploy` shells out to the local `newrelic-cli`.
