require "test_helper"

class TeacherTest < ActiveSupport::TestCase
  test "сам заполняет инициалы и короткое имя" do
    teacher = Teacher.create!(name: "Мария Иванова")
    assert_equal "МИ", teacher.initials
    assert_equal "Мария И.", teacher.short_name
  end

  test "новый преподаватель встаёт в конец списка" do
    teacher = Teacher.create!(name: "Новый Преподаватель")
    assert_equal Teacher.maximum(:position), teacher.position
    assert_equal teacher, Teacher.ordered.last
  end

  test "reorder! меняет порядок" do
    Teacher.reorder!([ teachers(:usov).id, teachers(:fil).id, 0 ])
    assert_equal [ teachers(:usov), teachers(:fil) ], Teacher.ordered.to_a
  end

  test "ограничивает главные факты" do
    teacher = teachers(:fil)
    teacher.highlights = Array.new(6) { "Факт" }
    assert_not teacher.valid?
    teacher.highlights = [ "x" * 221 ]
    assert_not teacher.valid?
  end
end
