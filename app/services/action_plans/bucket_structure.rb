module ActionPlans
  class BucketStructure
    # Older GEROT imports used "1.2<TAB>Title" alongside "1.2 - Title" in the Kanban.
    CODE = /\A(\d+(?:\.\d+)+)(?=[[:space:]]|[-–—])/
    KANBAN = /\A\d+(?:\.\d+)+[[:space:]]*[-–—]/

    attr_reader :buckets, :duplicates

    def initialize(buckets)
      @buckets = buckets.to_a
      @by_name = @buckets.group_by { |bucket| normalize(bucket.name) }
      @by_code = @buckets.group_by { |bucket| bucket.name.strip[CODE, 1] }
      @duplicates = {}
      @by_code.each do |code, group|
        next unless code && group.size == 2

        kanban, legacy = group.partition { |bucket| bucket.name.strip.match?(KANBAN) }
        next unless kanban.one? && legacy.one?
        next unless legacy.first.name.strip.start_with?("#{code}\t") ||
                    normalize(kanban.first.name) == normalize(legacy.first.name)

        @duplicates[legacy.first] = kanban.first
      end
    end

    def canonical
      buckets - duplicates.keys
    end

    def match(name)
      named = @by_name[normalize(name)]
      return named.first if named&.one?

      code = name.strip[CODE, 1]
      numbered = @by_code[code] if code
      numbered.first if numbered&.one?
    end

    private

    def normalize(name)
      I18n.transliterate(name).downcase.gsub(/[^a-z0-9]+/, " ").strip
    end
  end
end
