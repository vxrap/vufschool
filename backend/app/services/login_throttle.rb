# Защита входа от подбора пароля без возможности заблокировать сотрудника с одного адреса.
#
# Лимиты rate_limit в SessionsController считают попытки по адресу и по паре «почта + адрес»,
# поэтому чужие попытки с другого адреса не тратят бюджет владельца аккаунта. Этот модуль добавляет
# предохранитель от распределённого перебора: после FAILURE_LIMIT неудачных попыток для одной почты
# за час (со всех адресов вместе) вход в неё временно закрыт — кроме устройств, где этот сотрудник
# уже успешно входил (SessionsController::DEVICE_COOKIE). Успешный вход сбрасывает счётчик.
# Почта в ключах кэша хранится только в виде хэша.
module LoginThrottle
  FAILURE_LIMIT = 50
  WINDOW = 1.hour

  module_function

  def blocked?(email)
    Rails.cache.read(key(email)).to_i >= FAILURE_LIMIT
  end

  def record_failure(email)
    Rails.cache.increment(key(email), 1, expires_in: WINDOW)
  end

  def reset(email)
    Rails.cache.delete(key(email))
  end

  def key(email)
    "login-failures:#{digest(email)}"
  end

  def digest(email)
    OpenSSL::Digest::SHA256.hexdigest(email.to_s.strip.downcase)
  end
end
