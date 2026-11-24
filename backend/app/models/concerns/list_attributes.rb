# Нормализация jsonb-списков, которые приходят из админки:
# строки обрезаются, пустые элементы выбрасываются, лишние ключи отбрасываются.
module ListAttributes
  extend ActiveSupport::Concern

  class_methods do
    def string_list(*attributes)
      attributes.each do |attribute|
        normalizes attribute, with: ->(value) { ListAttributes.strings(value) }
      end
    end

    def object_list(attribute, keys:)
      normalizes attribute, with: ->(value) { ListAttributes.objects(value, keys) }
    end
  end

  def self.strings(value)
    return [] unless value.is_a?(Array)

    value.filter_map do |item|
      next unless item.is_a?(String) || item.is_a?(Numeric)

      item.to_s.strip.presence
    end
  end

  def self.objects(value, keys)
    return [] unless value.is_a?(Array)

    keys = keys.map(&:to_s)
    value.filter_map do |item|
      item = item.to_unsafe_h if item.respond_to?(:to_unsafe_h)
      next unless item.is_a?(Hash)

      cleaned = keys.index_with { |key| item[key].is_a?(String) || item[key].is_a?(Numeric) ? item[key].to_s.strip : "" }
      cleaned if cleaned.values.any?(&:present?)
    end
  end
end
