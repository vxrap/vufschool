class CreateLeads < ActiveRecord::Migration[8.1]
  def change
    create_table :leads do |t|
      t.integer :grade
      t.references :subject, foreign_key: { on_delete: :nullify }
      t.string :subject_name, null: false, default: ""
      t.string :goal
      t.string :lesson_format
      t.string :name, null: false
      t.string :phone, null: false
      t.string :contact_method, null: false, default: "call"
      t.string :status, null: false, default: "new"
      t.references :teacher, foreign_key: { on_delete: :nullify }
      t.datetime :trial_at
      t.datetime :consent_at, null: false
      t.jsonb :utm, null: false, default: {}
      t.string :referrer, null: false, default: ""

      t.timestamps
    end
    add_index :leads, :status
    add_index :leads, :created_at

    create_table :lead_events do |t|
      t.references :lead, null: false, foreign_key: { on_delete: :cascade }
      t.references :user, foreign_key: { on_delete: :nullify }
      t.string :kind, null: false
      t.text :body, null: false, default: ""
      t.jsonb :data, null: false, default: {}

      t.datetime :created_at, null: false
    end
  end
end
