require "csv"

class Api::Admin::LeadsController < Api::Admin::BaseController
  before_action :require_admin!, only: :destroy
  before_action :set_lead, only: %i[show update destroy]

  def index
    page, per = page_params
    scope = filtered_leads
    total = scope.count
    render json: {
      leads: scope.recent.includes(:teacher).offset((page - 1) * per).limit(per).map { AdminJson.lead(it) },
      meta: { page: page, per: per, total: total, pages: (total.to_f / per).ceil },
      status_counts: Lead.group(:status).count
    }
  end

  def show
    render json: { lead: AdminJson.lead(@lead, events: true) }
  end

  def update
    @lead.apply_changes!(lead_params.to_h, by: current_user)
    render json: { lead: AdminJson.lead(@lead.reload, events: true) }
  end

  def destroy
    @lead.destroy!
    head :no_content
  end

  def export
    leads = filtered_leads.recent.includes(:teacher).limit(10_000)
    csv = CSV.generate(col_sep: ";", force_quotes: true) do |rows|
      rows << %w[№ Дата Статус Имя Телефон Связаться Класс Предмет Цель Формат Преподаватель Пробное UTM-источник]
      leads.each do |l|
        rows << [ l.id, l.created_at.strftime("%d.%m.%Y %H:%M"), l.status_label, l.name, l.phone, l.contact_method_label,
                  l.grade, l.subject_name, l.goal_label, l.format_label, l.teacher&.name, l.trial_at&.strftime("%d.%m.%Y %H:%M"),
                  l.utm["utm_source"] ].map { csv_safe(it) }
      end
    end
    send_data "﻿#{csv}", type: "text/csv; charset=utf-8", filename: "zayavki-#{Time.zone.today}.csv"
  end

  private
    def set_lead
      @lead = Lead.includes(events: :user).find(params[:id])
    end

    def lead_params
      params.require(:lead).permit(*Lead::EDITABLE)
    end

    def filtered_leads
      scope = Lead.all
      case params[:status].to_s
      when "", "all" then nil
      when "open" then scope = scope.where(status: %w[new in_progress trial])
      else scope = scope.where(status: params[:status].to_s.split(","))
      end
      scope = scope.where(subject_id: params[:subject_id]) if params[:subject_id].present?
      scope = scope.where(teacher_id: params[:teacher_id]) if params[:teacher_id].present?
      scope = scope.where(grade: params[:grade]) if params[:grade].present?
      scope = scope.where(created_at: Date.parse(params[:from]).beginning_of_day..) if params[:from].present?
      scope = scope.where(created_at: ..Date.parse(params[:to]).end_of_day) if params[:to].present?
      if (q = params[:q].to_s.strip).present?
        digits = q.gsub(/\D/, "")
        pattern = "%#{Lead.sanitize_sql_like(q)}%"
        scope = digits.length >= 3 ? scope.where("leads.name ILIKE :p OR leads.phone LIKE :d", p: pattern, d: "%#{digits}%") : scope.where("leads.name ILIKE ?", pattern)
      end
      scope
    rescue Date::Error
      scope
    end

    # Защита от формул в Excel: значения, начинающиеся с = + - @, превращаются в текст.
    def csv_safe(value)
      text = value.to_s
      text.match?(/\A[=+\-@\t\r]/) ? "'#{text}" : text
    end
end
