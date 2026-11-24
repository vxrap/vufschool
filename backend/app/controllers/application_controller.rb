# База для публичных HTML-страниц. Админка — отдельный SPA (см. AdminSpaController и Api::Admin).
class ApplicationController < ActionController::Base
  layout "site"
  helper_method :site

  private
    def site
      @site ||= SiteSetting.current
    end
end
