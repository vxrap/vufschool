# Только абсолютные https-ссылки: защищает от javascript:/data: в href.
class HttpsUrlValidator < ActiveModel::EachValidator
  def validate_each(record, attribute, value)
    return if value.blank?

    uri = URI.parse(value)
    valid = uri.is_a?(URI::HTTPS) && uri.host.present? && !value.match?(/\s/)
    record.errors.add(attribute, :https_url) unless valid
  rescue URI::InvalidURIError
    record.errors.add(attribute, :https_url)
  end
end
