class Api::Admin::BaseController < Api::BaseController
  include Authentication

  prepend_before_action { response.headers["Cache-Control"] = "no-store" }

  private
    def require_admin!
      render_error(:forbidden, "Это доступно только администратору") unless current_user&.admin?
    end

    def page_params
      page = params[:page].to_i.clamp(1, 10_000)
      per = (params[:per].presence || 25).to_i.clamp(1, 100)
      [ page, per ]
    end
end
