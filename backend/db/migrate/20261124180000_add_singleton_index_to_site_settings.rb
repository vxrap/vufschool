# Настройки сайта — одна запись: уникальный индекс по константе не даст создать вторую
# даже при одновременном первом обращении (SiteSetting.current ловит RecordNotUnique).
class AddSingletonIndexToSiteSettings < ActiveRecord::Migration[8.1]
  def change
    add_index :site_settings, "(true)", unique: true, name: "index_site_settings_singleton"
  end
end
