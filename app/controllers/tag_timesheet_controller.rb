class TagTimesheetController < ApplicationController
  layout 'admin'
  before_action :require_admin
  before_action :load_report

  MAX_PREFIXES = 20

  def index; end

  def export
    return render_404 unless @pivot

    send_data TagTimesheet::Pivot.csv(@pivot, users_in_columns: @users_in_columns),
              filename: "tags-#{@month_param}.csv",
              type: 'text/csv; charset=utf-8'
  end

  private

  def load_report
    @month_param = month_param
    @prefixes_param = params[:prefixes].to_s
    @users_in_columns = params[:users] == 'columns'
    month = begin
      Date.strptime(@month_param, '%Y-%m')
    rescue ArgumentError
      nil
    end
    prefixes = @prefixes_param.split(/[,;]/).map(&:strip).reject(&:blank?).first(MAX_PREFIXES)
    @pivot = if month
               TagTimesheet::Pivot.new(from: month.beginning_of_month, to: month.end_of_month, prefixes:, group_order:).build
             end
    @selected_month = month || User.current.today
    # Borné à 2000 : une date saisie de travers ne doit pas polluer la liste
    used = TimeEntry.where(tyear: 2000..User.current.today.year).distinct.pluck(:tyear)
    @years = (used + [@selected_month.year, User.current.today.year]).uniq.sort.reverse
  end

  # Deux listes (year + month) ou ancien lien month=AAAA-MM
  def group_order
    Setting.plugin_redmine_tag_timesheet['group_order'].to_s.split(/[,;]/).map(&:strip).reject(&:blank?)
  end

  def month_param
    return params[:month].to_s if params[:year].blank?

    format('%04d-%02d', params[:year].to_s.to_i, params[:month].to_s.to_i)
  end
end
