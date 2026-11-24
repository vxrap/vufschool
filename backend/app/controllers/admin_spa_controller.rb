# Отдаёт оболочку админки (собранный Vue SPA). Ассеты лежат в public/admin/assets,
# а сама оболочка — вне public/ (app/views/admin_spa/shell.html): статический сервер её не видит,
# поэтому она уходит только отсюда — с no-store, CSP и noindex.
class AdminSpaController < ActionController::Base
  class_attribute :shell_path, default: Rails.root.join("app", "views", "admin_spa", "shell.html")

  def show
    response.headers["Cache-Control"] = "no-store"
    response.headers["X-Robots-Tag"] = "noindex, nofollow"
    shell = self.class.shell_path
    if shell.exist?
      render html: shell.read.html_safe, layout: false # rubocop:disable Rails/OutputSafety -- собранный нами файл
    else
      render plain: "Админка не собрана. Выполните в папке admin: npm install && npm run build " \
                    "(или запустите npm run dev и откройте http://localhost:5173/admin/).", status: :service_unavailable
    end
  end
end
