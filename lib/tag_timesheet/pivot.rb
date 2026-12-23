require 'csv'

module TagTimesheet
  # Time entries of issues, summed per user and per tag, in days (hours / 8).
  # Without prefixes, every tag with time in the month is listed.
  class Pivot
    HOURS_PER_DAY = 8.0

    # lines : [libellé, jours par colonne]
    Grid = Struct.new(:columns, :lines, :totals, keyword_init: true)

    Result = Struct.new(:tags, :logins, :rows, :archived_tags, keyword_init: true) do
      def label(tag)
        archived_tags.include?(tag) ? "#{tag} (#{I18n.t(:tag_timesheet_archived)})" : tag
      end

      def grid(users_in_columns: false)
        labels = tags.map { |tag| label(tag) }
        by_user = logins.map { |login| tags.map { |tag| rows[login][tag] } }
        by_tag = tags.map { |tag| logins.map { |login| rows[login][tag] } }
        columns, names, days, across = users_in_columns ? [logins, labels, by_tag, by_user] : [labels, logins, by_user, by_tag]
        Grid.new(columns:, lines: names.zip(days), totals: across.map(&:sum))
      end
    end

    def self.csv(result, users_in_columns: false)
      grid = result.grid(users_in_columns:)
      body = CSV.generate(col_sep: ';') do |csv|
        csv << [users_in_columns ? 'Tag' : 'Login', *grid.columns, 'Total']
        grid.lines.each { |name, days| csv << [name, *days.map { |d| format_days(d) }, format_days(days.sum)] }
        csv << ['Total', *grid.totals.map { |d| format_days(d) }, '']
      end
      "\uFEFF#{body}"
    end

    def self.format_days(value)
      format('%.2f', value).tr('.', ',')
    end

    def initialize(from:, to:, prefixes:, group_order: [])
      @from = from
      @to = to
      @prefixes = prefixes
      @group_order = group_order.map(&:downcase)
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
      Result.new(tags:, logins: sort_logins(rows.keys), rows:, archived_tags:)
    end

    private

    # Un agent de plusieurs groupes suit le premier de la liste ; hors liste, à la fin.
    def sort_logins(logins)
      ranks = Hash.new(@group_order.size)
      if @group_order.any?
        User.where(login: logins).includes(:groups).each do |user|
          rank = user.groups.filter_map { |group| @group_order.index(group.lastname.downcase) }.min
          ranks[user.login] = rank if rank
        end
      end
      logins.sort_by { |login| [ranks[login], login] }
    end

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
