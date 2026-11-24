# validates :details, object_list: { max_items: 10, lengths: { "title" => 80, "text" => 2000 }, required: %w[title] }
class ObjectListValidator < ActiveModel::EachValidator
  def validate_each(record, attribute, value)
    unless value.is_a?(Array) && value.all?(Hash)
      record.errors.add(attribute, :invalid)
      return
    end

    max_items = options.fetch(:max_items, 20)
    lengths = options.fetch(:lengths)
    required = Array(options[:required])
    record.errors.add(attribute, :too_many_items, count: max_items) if value.size > max_items

    value.each_with_index do |item, index|
      lengths.each do |key, max|
        text = item[key].to_s
        record.errors.add(attribute, :item_too_long, count: max, item: "№#{index + 1}") if text.length > max
      end
      required.each do |key|
        record.errors.add(attribute, :item_blank, item: "№#{index + 1}") if item[key].blank?
      end
      if (allowed = options[:allowed]) && (bad = allowed.find { |key, values| !values.include?(item[key]) })
        record.errors.add(attribute, :item_invalid, item: "№#{index + 1}", key: bad.first)
      end
    end
  end
end
