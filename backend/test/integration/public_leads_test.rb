require "test_helper"

class PublicLeadsTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  test "создаёт заявку, пишет её в ленту и ставит уведомление в очередь" do
    assert_difference -> { Lead.count } => 1, -> { LeadEvent.count } => 1 do
      assert_enqueued_with(job: LeadNotificationJob) do
        post api_leads_path, params: lead_payload.merge(utm: { utm_source: "yandex", evil: "1" }, referrer: "https://ya.ru/"), as: :json
      end
    end
    assert_response :created
    lead = Lead.last
    assert_equal [ 8, "Физика", "79991112233", "messenger", "group", "new" ],
                 [ lead.grade, lead.subject_name, lead.phone, lead.contact_method, lead.lesson_format, lead.status ]
    assert_equal({ "utm_source" => "yandex" }, lead.utm)
    assert lead.consent_at.present?
  end

  test "клиент не может задать статус, преподавателя и время согласия" do
    payload = lead_payload(status: "enrolled", teacher_id: teachers(:fil).id, consent_at: 1.year.ago)
    post api_leads_path, params: payload, as: :json
    assert_response :created
    lead = Lead.last
    assert_equal "new", lead.status
    assert_nil lead.teacher_id
    assert_in_delta Time.current, lead.consent_at, 5
  end

  test "возвращает понятные ошибки валидации" do
    post api_leads_path, params: lead_payload(phone: "123", consent: false, subject: "unknown"), as: :json
    assert_response :unprocessable_content
    assert_equal %w[consent_at phone subject], json["errors"].keys.sort
  end

  test "скрытый предмет нельзя выбрать" do
    post api_leads_path, params: lead_payload(subject: "hidden"), as: :json
    assert_response :unprocessable_content
    assert json["errors"].key?("subject")
  end

  test "бот с заполненной ловушкой получает «успех», но заявка не создаётся" do
    assert_no_difference -> { Lead.count } do
      post api_leads_path, params: lead_payload.merge(website: "http://spam"), as: :json
    end
    assert_response :created
  end

  test "слишком быстрая отправка отсеивается молча" do
    assert_no_difference -> { Lead.count } do
      post api_leads_path, params: lead_payload.merge(form_token: FormToken.generate), as: :json
    end
    assert_response :created
  end

  test "без токена формы просим обновить страницу" do
    assert_no_difference -> { Lead.count } do
      post api_leads_path, params: lead_payload.merge(form_token: "forged"), as: :json
    end
    assert_response :unprocessable_content
    assert_equal "form_token", json["code"]
  end

  test "ограничивает частоту заявок с одного IP" do
    5.times do |i|
      post api_leads_path, params: lead_payload(phone: "7999000000#{i}"), as: :json
      assert_response :created
    end
    post api_leads_path, params: lead_payload, as: :json
    assert_response :too_many_requests
  end

  test "без CSRF-токена запрос отклоняется" do
    with_forgery_protection do
      assert_no_difference -> { Lead.count } do
        post api_leads_path, params: lead_payload, as: :json
      end
      assert_response :unprocessable_content
      assert_equal "csrf", json["code"]
    end
  end

  test "уведомление в Telegram содержит заявку и ссылку на админку" do
    lead = leads(:fresh)
    text = LeadNotifier.new(lead).message
    assert_includes text, "Анна, +7 (999) 123-45-67"
    assert_includes text, "Физика"
    assert_includes text, "/admin/leads/#{lead.id}"
  end
end
