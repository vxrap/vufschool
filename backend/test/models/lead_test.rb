require "test_helper"

class LeadTest < ActiveSupport::TestCase
  def build(attrs = {})
    Lead.new({ name: " Анна  Петровна ", phone: "8 (999) 123-45-67", contact_method: "call", consent_at: Time.current,
               grade: 7, subject: subjects(:math) }.merge(attrs))
  end

  test "нормализует телефон и имя" do
    lead = build
    assert_equal "79991234567", lead.phone
    assert_equal "Анна Петровна", lead.name
    assert_equal "+7 (999) 123-45-67", lead.phone_display
    assert_equal "79991234567", build(phone: "9991234567").phone
  end

  test "отклоняет неполный телефон, чужой класс и неизвестный статус" do
    lead = build(phone: "+7 999 12", grade: 11, status: "hacked")
    assert_not lead.valid?
    assert lead.errors.of_kind?(:phone, :invalid)
    assert lead.errors.of_kind?(:grade, :inclusion)
    assert lead.errors.key?(:status)
  end

  test "без согласия заявка не сохраняется" do
    lead = build(consent_at: nil)
    assert_not lead.valid?
    assert lead.errors.key?(:consent_at)
  end

  test "публичная форма требует класс и предмет" do
    lead = build(grade: nil, subject: nil)
    assert lead.valid?, "в админке можно без класса и предмета"
    assert_not lead.valid?(:public_form)
    assert lead.errors.key?(:grade)
    assert lead.errors.key?(:subject)
  end

  test "запоминает название предмета" do
    lead = build
    lead.save!
    assert_equal "Математика", lead.subject_name
  end

  test "оставляет только UTM-метки" do
    lead = build(utm: { "utm_source" => "yandex", "evil" => "x", "utm_campaign" => "a" * 500 })
    assert_equal %w[utm_campaign utm_source], lead.utm.keys.sort
    assert_equal 120, lead.utm["utm_campaign"].length
  end

  test "apply_changes! пишет историю изменений" do
    lead = leads(:fresh)
    user = users(:manager)
    trial = 2.days.from_now.change(usec: 0)
    lead.apply_changes!({ "status" => "trial", "teacher_id" => teachers(:usov).id, "trial_at" => trial, "name" => "Анна С." }, by: user)

    assert_equal %w[status teacher trial edit], lead.events.map(&:kind)
    status = lead.events.find_by(kind: "status")
    assert_equal({ "from" => "new", "to" => "trial" }, status.data)
    assert_equal user, status.user
    assert_equal "Артём Усов", lead.events.find_by(kind: "teacher").data["to"]
    assert_equal [ "name" ], lead.events.find_by(kind: "edit").data["fields"]
  end

  test "apply_changes! игнорирует поля вне белого списка" do
    lead = leads(:fresh)
    lead.apply_changes!({ "consent_at" => nil, "created_at" => 1.year.ago }, by: users(:admin))
    assert lead.reload.consent_at.present?
    assert_empty lead.events
  end
end
