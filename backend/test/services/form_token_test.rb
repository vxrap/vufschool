require "test_helper"

class FormTokenTest < ActiveSupport::TestCase
  test "принимает токен, выданный больше трёх секунд назад" do
    assert_equal :ok, FormToken.check(FormToken.generate(now: 5.seconds.ago))
  end

  test "отсекает слишком быструю отправку" do
    assert_equal :too_fast, FormToken.check(FormToken.generate)
  end

  test "отклоняет подделку, мусор и просроченный токен" do
    assert_equal :invalid, FormToken.check("forged--token")
    assert_equal :invalid, FormToken.check(nil)
    assert_equal :invalid, FormToken.check({ "a" => 1 })
    old = FormToken.generate
    travel_to(2.days.from_now) { assert_equal :invalid, FormToken.check(old) }
    other = Rails.application.message_verifier("other").generate(5.minutes.ago.to_i)
    assert_equal :invalid, FormToken.check(other)
  end
end
