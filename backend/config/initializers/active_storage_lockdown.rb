# Движок Active Storage по умолчанию открывает всем прямые загрузки (POST /rails/active_storage/direct_uploads)
# и запись в Disk-сервис (PUT /rails/active_storage/disk/:token), а его прокси отдаёт и обрабатывает
# через libvips любой blob по подписанному id. Приложению это не нужно: фото загружает только
# сотрудник через POST /api/admin/teachers/:id/photo (PhotoProcessor), а сайт показывает фото преподавателей.
#
# Поэтому (находка аудита activestorage-engine-routes:anonymous-direct-upload-and-variant-processing):
#   - прямые загрузки и запись в Disk-сервис отвечают 404;
#   - прокси и редиректы находят только blob-ы, прикреплённые как фото преподавателя;
#   - ответы прокси кэшируются на сутки, а не на 100 лет: копии удалённого фото в кэше Thruster
#     и браузеров живут не дольше суток;
#   - libvips не запускает загрузчики, которые сам помечает небезопасными (magick, svg, pdf, matlab…).
#     Rails ≥ 8.1.3.1 включает это сам; явный вызов страхует PhotoProcessor, который работает с ruby-vips напрямую.
require "vips"

Vips.block_untrusted(true)

module ActiveStorageLockdown
  module NotFound
    def create
      head :not_found
    end

    def update
      head :not_found
    end
  end

  module TeacherPhotosOnly
    private
      def blob_scope
        super.where(id: ActiveStorage::Attachment.where(record_type: "Teacher", name: "photo").select(:blob_id))
      end
  end

  module BoundedCache
    TTL = 1.day

    private
      def http_cache_forever(public: false)
        expires_in TTL, public: public
        yield if stale?(etag: request.fullpath, public: public)
      end
  end

  def self.apply!
    ActiveStorage::DirectUploadsController.prepend(NotFound) unless ActiveStorage::DirectUploadsController < NotFound
    ActiveStorage::DiskController.prepend(NotFound) unless ActiveStorage::DiskController < NotFound
    [
      ActiveStorage::Blobs::ProxyController, ActiveStorage::Blobs::RedirectController,
      ActiveStorage::Representations::ProxyController, ActiveStorage::Representations::RedirectController
    ].each { |controller| controller.prepend(TeacherPhotosOnly) unless controller < TeacherPhotosOnly }
    [ ActiveStorage::Blobs::ProxyController, ActiveStorage::Representations::ProxyController ].each do |controller|
      controller.prepend(BoundedCache) unless controller < BoundedCache
    end
  end
end

Rails.application.config.to_prepare { ActiveStorageLockdown.apply! }

# HTML, SVG и скрипты, если они всё же окажутся в хранилище, отдаются только как вложение.
Rails.application.config.active_storage.content_types_to_serve_as_binary |= %w[text/javascript application/javascript]
