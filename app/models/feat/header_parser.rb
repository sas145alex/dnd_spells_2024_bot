# Reads the type label and the prerequisites from the italic header a feat description starts
# with ("*Общая черта (требование: уровень 4+, эльф)*"), for the one-off prefill of the structured
# columns. Never scans the description body: it mentions abilities, proficiencies and other feats
# that are effects, not requirements.
class Feat::HeaderParser
  MAX_HEADER_LINES = 2

  TYPE_LABELS = [
    [/\A(?:универсальная|общая) черта\z/, "Общая черта"],
    [/\Aчерт[аы] пути .+\z/, "Черта пути"],
    [/\Aчерт[аы] планарного договора\z/, "Черта планарного договора"],
    [/\Aчерт[аы] драконьей метки\z/, "Черта драконьей метки"],
    [/\Aчерт[аы] темного дара\z/, "Тёмный дар"],
    [/\Aчерт[аы] боевого стиля\z/, "Черта боевого стиля"],
    [/\Aчерт[аы] происхождения\z/, "Черта происхождения"],
    [/\A(?:эпический дар|черт[аы] эпического дара)\z/, "Эпический дар"]
  ].freeze

  TYPE_LABEL_START = /\A(?:универсальная черта|общая черта|черт[аы] |эпический дар)/
  REQUIREMENT_START = /\A(?:требован|необходим)/
  REQUIREMENT_MARKER = /требовани[ея]|требуется|необходим(?:ое|ые) услови[ея]/
  LABEL_END = /\(|требован|необходим|требуется/
  PROHIBITION = /не можете иметь|не должно быть|нельзя иметь|отсутстви/
  LEVEL_PATTERNS = [/(\d+)(?:-й)?\s*\+?\s*уровен/, /уровень\s*(\d+)/].freeze
  ABILITY_NAMES = /\A(?:(?:сила|ловкость|телосложение|интеллект|мудрость|харизма)(?:\s+или\s+|\s*))+\z/

  KIND_PATTERNS = {
    "ability_score" => /13\s*\+/,
    "spellcasting" => /заклинани|магия договора/,
    "martial" => /боевой стиль|оружейные приемы/,
    "proficiency" => /владени/,
    "species" => /эльф|кованый|ченжлинг|калаштар|шифтер|гоблин|багбир|багбер/,
    "feat" => /(?<![[:alpha:]])черт[аыуе](?![[:alpha:]])/,
    "setting" => /кампани/
  }.freeze

  def self.call(description)
    new(description).call
  end

  def initialize(description)
    @description = description.to_s
  end

  def call
    type_title = nil
    requirement_parts = []
    unclassified = []

    header_lines.each do |line|
      label, requirements = split_line(line)
      if label.present?
        matched = TYPE_LABELS.find { |pattern, _| label.match?(pattern) }
        matched ? type_title ||= matched.last : unclassified << label
      end
      requirement_parts.concat(requirement_parts_of(requirements))
    end

    requirement_text = requirement_parts.join(", ")
    unclassified.concat(requirement_parts.reject { |part| recognized?(part) })

    {
      type_title: type_title,
      min_level: min_level_in(requirement_text),
      requirement_kinds: kinds_in(requirement_text),
      unclassified: unclassified
    }
  end

  private

  attr_reader :description

  def header_lines
    lines = description.split("\n").map(&:strip).reject(&:empty?)
    lines.first(MAX_HEADER_LINES).take_while { |line| header_line?(line) }.map { |line| normalize(line) }
  end

  def header_line?(line)
    return true if line.match?(/\A\*(?!\*)/)

    normalized = normalize(line)
    normalized.match?(TYPE_LABEL_START) || normalized.match?(REQUIREMENT_START)
  end

  def normalize(line)
    line.downcase.tr("ё", "е").gsub(/\A[*\s]+|[*\s]+\z/, "")
  end

  # "черта драконьей метки (требования: кампания в эберроне, …)" → the label before the
  # bracket / marker, and the text after the marker.
  def split_line(line)
    label = line.split(LABEL_END, 2).first.to_s.strip
    marker = line.match(REQUIREMENT_MARKER)
    requirements = marker ? marker.post_match.sub(/\A\s*:?\s*/, "").sub(/[)*\s]+\z/, "") : ""
    [label, requirements]
  end

  def requirement_parts_of(requirements)
    requirements.split(",").map(&:strip).reject { |part| part.empty? || part.match?(PROHIBITION) }
  end

  def recognized?(part)
    LEVEL_PATTERNS.any? { |pattern| part.match?(pattern) } ||
      KIND_PATTERNS.values.any? { |pattern| part.match?(pattern) } ||
      part.match?(ABILITY_NAMES)
  end

  def min_level_in(text)
    LEVEL_PATTERNS.each do |pattern|
      match = text.match(pattern)
      return match[1].to_i if match
    end
    nil
  end

  # Matched against the whole remaining text, not per part: in "интеллект, мудрость или
  # харизма 13+" the comma sits inside one condition.
  def kinds_in(text)
    KIND_PATTERNS.select { |_, pattern| text.match?(pattern) }.keys
  end
end
