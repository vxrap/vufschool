# Приводит загруженное фото к безопасному виду до сохранения:
# проверяет тип по содержимому и размеры, поворачивает по EXIF, удаляет метаданные (в т. ч. GPS),
# уменьшает до 2000 px и пересохраняет в JPEG. Возвращает Tempfile.
class PhotoProcessor
  class Error < StandardError; end

  MAX_PIXELS = 40_000_000
  MAX_SIDE = 2000

  def self.call(upload)
    new(upload).call
  end

  def initialize(upload)
    @upload = upload
  end

  def call
    raise Error, "Файл не выбран" unless @upload.respond_to?(:tempfile)
    raise Error, "Файл больше 10 МБ" if @upload.size > Teacher::PHOTO_MAX_SIZE
    raise Error, "Файл пустой" if @upload.size.zero?

    type = Marcel::MimeType.for(Pathname.new(@upload.tempfile.path))
    raise Error, "Нужен JPEG, PNG или WebP" unless Teacher::PHOTO_TYPES.include?(type)

    image = Vips::Image.new_from_file(@upload.tempfile.path, access: :sequential)
    raise Error, "Слишком большое изображение" if image.width.to_i * image.height.to_i > MAX_PIXELS

    pipeline = ImageProcessing::Vips.source(@upload.tempfile.path)
    pipeline = pipeline.flatten(background: [ 255, 255, 255 ]) if image.has_alpha?
    pipeline.resize_to_limit(MAX_SIDE, MAX_SIDE).convert("jpg").saver(quality: 88, strip: true).call
  rescue Vips::Error
    raise Error, "Не удалось прочитать изображение"
  end
end
