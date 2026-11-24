# validates :topics, string_list: { max_items: 12, max_length: 80 }
class StringListValidator < ActiveModel::EachValidator
  def validate_each(record, attribute, value)
    unless value.is_a?(Array) && value.all?(String)
      record.errors.add(attribute, :invalid)
      return
    end

    max_items = options.fetch(:max_items, 20)
    max_length = options.fetch(:max_length, 300)
    record.errors.add(attribute, :too_many_items, count: max_items) if value.size > max_items
    if (long = value.find { it.length > max_length })
      record.errors.add(attribute, :item_too_long, count: max_length, item: long.truncate(30))
    end
  end
end
