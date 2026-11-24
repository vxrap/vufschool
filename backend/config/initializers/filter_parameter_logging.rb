# Configure parameters to be partially matched (e.g. passw matches password) and filtered from the log file.
# Use this to limit dissemination of sensitive information.
# See the ActiveSupport::ParameterFilter documentation for supported notations and behaviors.
# Персональные данные из заявок (имя, телефон, заметки, поиск, откуда пришли) тоже не пишем в логи:
# ключ name фильтруется на любом уровне вложенности, а не только как lead.name.
Rails.application.config.filter_parameters += [
  :passw, :email, :secret, :token, :_key, :crypt, :salt, :certificate, :otp, :ssn, :cvv, :cvc,
  :phone, /\Aname\z/, :referrer, :body, /\Aq\z/
]
