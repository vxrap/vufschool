# Ключи шифрования атрибутов (токен Telegram-бота).
# Если ключей нет в credentials (active_record_encryption.*), они выводятся из secret_key_base —
# тогда для продакшена достаточно одного секрета SECRET_KEY_BASE / RAILS_MASTER_KEY.
Rails.application.configure do
  credentials = Rails.application.credentials.active_record_encryption
  next if credentials.present?

  generator = ActiveSupport::KeyGenerator.new(Rails.application.secret_key_base, iterations: 1000,
                                              hash_digest_class: OpenSSL::Digest::SHA256)
  derive = ->(name) { generator.generate_key("vuf-school/active-record-encryption/#{name}", 32).unpack1("H*") }

  config.active_record.encryption.primary_key = derive.call("primary")
  config.active_record.encryption.deterministic_key = derive.call("deterministic")
  config.active_record.encryption.key_derivation_salt = derive.call("salt")
end
