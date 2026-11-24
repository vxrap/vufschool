class CreateTeachers < ActiveRecord::Migration[8.1]
  def change
    create_table :teachers do |t|
      t.string :name, null: false
      t.string :short_name, null: false, default: ""
      t.string :initials, null: false, default: ""
      t.jsonb :highlights, null: false, default: []
      t.string :details_label, null: false, default: "Все дипломы и образование"
      t.jsonb :details, null: false, default: []
      t.integer :position, null: false, default: 0
      t.boolean :published, null: false, default: true

      t.timestamps
    end
    add_index :teachers, :position

    create_table :teacher_subjects do |t|
      t.references :teacher, null: false, foreign_key: { on_delete: :cascade }
      t.references :subject, null: false, foreign_key: { on_delete: :cascade }
      t.timestamps
    end
    add_index :teacher_subjects, [ :teacher_id, :subject_id ], unique: true
  end
end
