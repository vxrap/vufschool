class CreateSiteSettings < ActiveRecord::Migration[8.1]
  def change
    create_table :site_settings do |t|
      # Контакты
      t.string :phone, null: false, default: ""
      t.string :phone_note, null: false, default: ""
      t.string :telegram_url, null: false, default: ""
      t.string :max_url, null: false, default: ""
      t.string :vk_url, null: false, default: ""
      t.string :email, null: false, default: ""
      # Реквизиты
      t.string :legal_name, null: false, default: ""
      t.string :inn, null: false, default: ""
      t.string :ogrn, null: false, default: ""
      # Цены
      t.integer :price_individual, null: false, default: 1500
      t.integer :price_group, null: false, default: 1500
      t.boolean :price_from, null: false, default: true
      t.string :lesson_duration, null: false, default: ""
      t.string :group_size, null: false, default: ""
      t.jsonb :price_included, null: false, default: []
      t.jsonb :price_rows, null: false, default: []
      t.text :price_note, null: false, default: ""
      # Главный экран
      t.string :hero_eyebrow, null: false, default: ""
      t.string :hero_title, null: false, default: ""
      t.text :hero_lead, null: false, default: ""
      t.string :picker_title, null: false, default: ""
      t.string :platforms, null: false, default: ""
      # Блоки главной
      t.jsonb :credentials, null: false, default: []
      t.jsonb :goals, null: false, default: []
      t.jsonb :steps, null: false, default: []
      t.jsonb :benefits, null: false, default: []
      t.string :signup_title, null: false, default: ""
      t.text :signup_text, null: false, default: ""
      t.jsonb :signup_steps, null: false, default: []
      t.text :footer_text, null: false, default: ""
      # SEO и аналитика
      t.string :seo_title, null: false, default: ""
      t.text :seo_description, null: false, default: ""
      t.string :yandex_metrika_id, null: false, default: ""
      # Уведомления о заявках
      t.text :telegram_bot_token
      t.string :telegram_chat_ids, null: false, default: ""
      t.string :notify_emails, null: false, default: ""

      t.timestamps
    end
  end
end
