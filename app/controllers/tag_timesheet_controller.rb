class TagTimesheetController < ApplicationController
  layout 'admin'
  before_action :require_admin
  before_action :load_report

  MAX_PREFIXES = 20

  def index; end

  def export
    return render_404 unless @pivot

    send_data TagTimesheet::Pivot.csv(@pivot),
              filename: "tags-#{@month_param}.csv",
              type: 'text/csv; charset=utf-8'
  end

  private

  def load_report
    @month_param = params[:month].to_s
    @prefixes_param = params[:prefixes].to_s
    month = begin
      Date.strptime(@month_param, '%Y-%m')
    rescue ArgumentError
      nil
    end
    prefixes = @prefixes_param.split(/[,;]/).map(&:strip).reject(&:blank?).first(MAX_PREFIXES)
    @pivot = if month && prefixes.any?
               TagTimesheet::Pivot.new(from: month.beginning_of_month, to: month.end_of_month, prefixes:).build
             end
  end
end
