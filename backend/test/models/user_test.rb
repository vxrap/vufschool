require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "нормализует почту" do
    user = User.new(email_address: " DOWNCASED@EXAMPLE.COM ")
    assert_equal("downcased@example.com", user.email_address)
  end

  test "пароль не короче 10 символов" do
    user = User.new(email_address: "new@example.com", name: "Новый", password: "short")
    assert_not user.valid?
    assert user.errors.key?(:password)
  end

  test "роль только из списка" do
    user = users(:manager)
    user.role = "root"
    assert_not user.valid?
  end

  test "последний активный администратор" do
    assert users(:admin).last_active_admin?
    User.create!(email_address: "second@example.com", name: "Второй", role: "admin", password: "long-enough-password")
    assert_not users(:admin).last_active_admin?
  end
end
