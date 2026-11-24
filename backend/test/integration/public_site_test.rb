require "test_helper"

class PublicSiteTest < ActionDispatch::IntegrationTest
  test "главная собирается из базы" do
    get root_path
    assert_response :ok
    assert_select "h1 .mark", "ОГЭ"
    assert_equal [ "Артём Филимонов", "Артём Усов" ], css_select(".tcard h3").map(&:text)
    assert_select ".stab", 2, "скрытый предмет не показывается"
    assert_select ".review__tag", "пример"
    assert_select "#form[data-form-token]"
    assert_includes response.body, "от 1 500 ₽"
    assert_select ".faq .qa p", /от 1 500 ₽\. Звоните: \+7 \(993\) 605-52-10/
  end

  test "на странице есть CSRF-токен для формы" do
    with_forgery_protection do
      get root_path
      assert_select "meta[name=csrf-token]"
    end
  end

  test "строгая CSP и никаких исполняемых инлайн-скриптов" do
    get root_path
    csp = response.headers["Content-Security-Policy"]
    assert_match(/script-src 'self' 'nonce-/, csp)
    assert_match(/style-src 'self'(;|$)/, csp)
    assert_match(/frame-ancestors 'none'/, csp)
    assert_no_match(/unsafe-inline|unsafe-eval|mc\.yandex/, csp)

    html = Nokogiri::HTML(response.body)
    html.css("script").each do |script|
      next if script["src"]

      assert_includes %w[application/json application/ld+json], script["type"], "инлайновый скрипт: #{script.to_html.truncate(80)}"
    end
    assert_empty html.css("[style]"), "инлайн-стили нарушили бы CSP"
  end

  test "Яндекс Метрика разрешается в CSP только при указанном счётчике" do
    SiteSetting.current.update!(yandex_metrika_id: "12345678")
    get root_path
    assert_match %r{script-src 'self' https://mc.yandex.ru}, response.headers["Content-Security-Policy"]
    assert_includes response.body, %("metrika":"12345678")
  end

  test "текст из админки экранируется" do
    SiteSetting.current.update!(hero_title: "<script>alert(1)</script> **ОГЭ**", hero_lead: "<img src=x onerror=alert(1)>")
    Teacher.first.update!(highlights: [ "<b onmouseover=alert(1)>x</b>" ])
    get root_path
    assert_not_includes response.body, "<script>alert(1)"
    assert_not_includes response.body, "<img src=x"
    assert_not_includes response.body, "<b onmouseover"
    assert_includes response.body, "&lt;script&gt;alert(1)&lt;/script&gt;"
  end

  test "данные для скриптов в JSON не ломают разметку" do
    Teacher.first.update!(short_name: "</script><script>alert(1)</script>")
    get root_path
    assert_not_includes response.body, "</script><script>alert(1)"
  end

  test "юридическая страница: Markdown без HTML и опасных ссылок" do
    Page.create!(slug: "privacy", title: "Политика", body: <<~MD)
      ## Раздел

      Текст [[заполнить]] и [ссылка](javascript:alert(1)) и [почта](mailto:a@b.ru)

      <script>alert(1)</script><img src=x onerror=alert(1)>
    MD
    get privacy_path
    assert_response :ok
    assert_select ".legal__body h2", "Раздел"
    assert_select ".legal__body mark", "заполнить"
    assert_select ".legal__body a[href^='javascript']", 0
    assert_select ".legal__body a[href='mailto:a@b.ru']"
    assert_not_includes response.body, "<script>alert(1)"
    assert_not_includes response.body, "onerror"
  end

  test "незаполненный документ" do
    get offer_path
    assert_response :ok
    assert_select "h1", "Договор-оферта"
  end

  test "robots.txt и sitemap.xml" do
    get "/robots.txt"
    assert_response :ok
    assert_includes response.body, "Disallow: /admin"
    assert_includes response.body, "Sitemap: http://www.example.com/sitemap.xml"

    get "/sitemap.xml"
    assert_response :ok
    assert_includes response.body, "<loc>http://www.example.com/privacy</loc>"
  end

  test "оболочка админки отдаётся на любой путь /admin без кэша и индексации" do
    shell = Tempfile.new([ "spa", ".html" ])
    shell.write(%(<!doctype html><div id="app"></div><script type="module" src="/admin/assets/index.js"></script>))
    shell.flush
    original = AdminSpaController.shell_path
    AdminSpaController.shell_path = Pathname.new(shell.path)
    get "/admin/leads/42"
    assert_response :ok
    assert_includes response.body, %(<div id="app">)
    assert_equal "no-store", response.headers["Cache-Control"]
    assert_equal "noindex, nofollow", response.headers["X-Robots-Tag"]
    assert response.headers["Content-Security-Policy"].present?

    AdminSpaController.shell_path = Pathname.new("/nonexistent/spa.html")
    get "/admin"
    assert_response :service_unavailable
  ensure
    AdminSpaController.shell_path = original
  end
end
