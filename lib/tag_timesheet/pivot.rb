require 'csv'

module TagTimesheet
  # Time entries of issues, summed per user and per tag, in days (hours / 8).
  # Without prefixes, every tag with time in the month is listed.
  class Pivot
    HOURS_PER_DAY = 8.0

    Result = Struct.new(:tags, :rows, :tag_totals, :archived_tags, keyword_init: true) do
      def label(tag)
        archived_tags.include?(tag) ? "#{tag} (#{I18n.t(:tag_timesheet_archived)})" : tag
      end
    end

    def self.csv(result)
      header = ['Login', *result.tags.map { |tag| result.label(tag) }, 'Total']
      body = CSV.generate(col_sep: ';') do |csv|
        csv << header
        result.rows.sort.each do |login, cells|
          days = result.tags.map { |tag| cells[tag] }
          csv << [login, *days.map { |d| format_days(d) }, format_days(days.sum)]
        end
        csv << ['Total', *result.tags.map { |tag| format_days(result.tag_totals[tag]) }, '']
      end
      "\uFEFF#{body}"
    end

    def self.format_days(value)
      format('%.2f', value).tr('.', ',')
    end

    def initialize(from:, to:, prefixes:)
      @from = from
      @to = to
      @prefixes = prefixes
    end

    def build
      rows = {}
      archived_tags = Set.new
      records.each do |login, tag, archived, hours|
        rows[login] ||= Hash.new(0.0)
        rows[login][tag] += hours.to_f / HOURS_PER_DAY
        archived_tags << tag if ActiveModel::Type::Boolean.new.cast(archived)
      end
      tags = rows.values.flat_map(&:keys).uniq.sort
      tag_totals = tags.to_h { |tag| [tag, rows.values.sum { |cells| cells[tag] }] }
      Result.new(tags:, rows:, tag_totals:, archived_tags:)
    end

    private

    def records
      conditions = @prefixes.map { 'LOWER(at.name) LIKE ?' }
      values = @prefixes.map { |prefix| "#{ActiveRecord::Base.sanitize_sql_like(prefix.downcase)}%" }
      filter = conditions.any? ? "AND (#{conditions.join(' OR ')})" : ''
      archived = AdditionalTag.column_names.include?('archived') ? 'at.archived' : 'FALSE'
      sql = ActiveRecord::Base.sanitize_sql_array(
        [<<~SQL, @from, @to, *values]
          SELECT u.login, at.name, #{archived}, SUM(te.hours)
          FROM time_entries te
          JOIN users u ON u.id = te.user_id
          JOIN issues i ON i.id = te.issue_id
          JOIN #{AdditionalTagging.table_name} tg ON tg.taggable_type = 'Issue' AND tg.taggable_id = i.id
          JOIN #{AdditionalTag.table_name} at ON at.id = tg.tag_id
          WHERE te.spent_on BETWEEN ? AND ? #{filter}
          GROUP BY u.login, at.name, #{archived}
          ORDER BY at.name, u.login
        SQL
      )
      ActiveRecord::Base.connection.select_rows(sql)
    end
  end
end
