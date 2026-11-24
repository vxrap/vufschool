# Подписанный токен формы записи: время выдачи страницы.
# Бот без токена или отправивший форму быстрее MIN_FILL_TIME — не создаёт заявку.
module FormToken
  PURPOSE = "lead-form"
  TTL = 1.day
  MIN_FILL_TIME = 3.seconds

  module_function

  def generate(now: Time.current)
    verifier.generate(now.to_i, expires_in: TTL, purpose: PURPOSE)
  end

  # → :ok, :too_fast, :invalid
  def check(token, now: Time.current)
    issued_at = token.is_a?(String) && verifier.verified(token, purpose: PURPOSE)
    return :invalid unless issued_at.is_a?(Integer)

    now.to_i - issued_at < MIN_FILL_TIME.to_i ? :too_fast : :ok
  end

  def verifier
    Rails.application.message_verifier(PURPOSE)
  end
end
