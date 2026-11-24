require "test_helper"

class AdminContentTest < ActionDispatch::IntegrationTest
  setup { sign_in_as(users(:manager)) }

  def jpeg_upload(width = 640, height = 480)
    file = Tempfile.new([ "photo", ".jpg" ])
    file.binmode
    file.write(Vips::Image.black(width, height).write_to_buffer(".jpg"))
    file.rewind
    Rack::Test::UploadedFile.new(file.path, "image/jpeg", true, original_filename: "photo.jpg")
  end

  test "создание и правка преподавателя" do
    post api_admin_teachers_path, params: { teacher: { name: "Мария Иванова", highlights: [ "Факт", "" ],
                                                       details: [ { title: "Олимпиады", text: "Призёр" } ],
                                                       subject_ids: [ subjects(:math).id, 999_999 ] } }, as: :json
    assert_response :created
    teacher = Teacher.find(json.dig("teacher", "id"))
    assert_equal [ "Факт" ], teacher.highlights
    assert_equal [ subjects(:math) ], teacher.subjects
    assert_equal "МИ", teacher.initials

    patch api_admin_teacher_path(teacher), params: { teacher: { published: false, subject_ids: [] } }, as: :json
    assert_response :ok
    assert_not teacher.reload.published?
    assert_empty teacher.subjects
  end

  test "ошибки валидации преподавателя" do
    post api_admin_teachers_path, params: { teacher: { name: "" } }, as: :json
    assert_response :unprocessable_content
    assert json["errors"].key?("name")
  end

  test "загрузка, замена и удаление фото" do
    teacher = teachers(:fil)
    post api_admin_teacher_photo_path(teacher), params: { photo: jpeg_upload }
    assert_response :created
    assert teacher.reload.photo.attached?
    assert_equal "image/jpeg", teacher.photo.content_type
    assert_match %r{\A/rails/active_storage/representations/proxy/}, json.dig("teacher", "photo", "card")

    delete api_admin_teacher_photo_path(teacher), as: :json
    assert_response :ok
    assert_nil json.dig("teacher", "photo")
  end

  test "в фото нельзя подсунуть не-картинку" do
    file = Tempfile.new([ "evil", ".jpg" ])
    file.write("<html><script>alert(1)</script></html>")
    file.rewind
    post api_admin_teacher_photo_path(teachers(:fil)), params: { photo: Rack::Test::UploadedFile.new(file.path, "image/jpeg") }
    assert_response :unprocessable_content
    assert_not teachers(:fil).reload.photo.attached?
  end

  test "порядок преподавателей" do
    patch reorder_api_admin_teachers_path, params: { ids: [ teachers(:usov).id, teachers(:fil).id ] }, as: :json
    assert_response :ok
    assert_equal [ teachers(:usov).id, teachers(:fil).id ], json["teachers"].map { it["id"] }
  end

  test "предметы: код только латиницей, преподаватели назначаются" do
    post api_admin_subjects_path, params: { subject: { key: "Био логия", name: "Биология" } }, as: :json
    assert_response :unprocessable_content

    post api_admin_subjects_path, params: { subject: { key: "bio", name: "Биология", topics: [ "Клетка" ], teacher_ids: [ teachers(:usov).id ] } }, as: :json
    assert_response :created
    assert_equal [ teachers(:usov).id ], json.dig("subject", "teacher_ids")
  end

  test "удаление предмета не удаляет заявки" do
    delete api_admin_subject_path(subjects(:phys)), as: :json
    assert_response :no_content
    lead = leads(:fresh).reload
    assert_nil lead.subject_id
    assert_equal "Физика", lead.subject_name
  end

  test "отзывы и вопросы" do
    post api_admin_reviews_path, params: { review: { author_name: "Ольга", author_caption: "мама", body: "Спасибо!", rating: 5 } }, as: :json
    assert_response :created
    patch api_admin_review_path(reviews(:example)), params: { review: { example: false, rating: 9 } }, as: :json
    assert_response :unprocessable_content

    post api_admin_faq_items_path, params: { faq_item: { question: "Есть скидки?", answer: "Да, на пакеты." } }, as: :json
    assert_response :created
    delete api_admin_faq_item_path(faq_items(:price)), as: :json
    assert_response :no_content
  end

  test "юридические страницы" do
    get api_admin_pages_path, as: :json
    assert_equal %w[privacy offer], json["pages"].map { it["slug"] }

    patch api_admin_page_path("privacy"), params: { page: { title: "Политика", body: "## Раздел\n\nТекст" } }, as: :json
    assert_response :ok
    assert_equal "Политика", Page.find_by!(slug: "privacy").title

    get api_admin_page_path("secret"), as: :json
    assert_response :not_found
  end
end
