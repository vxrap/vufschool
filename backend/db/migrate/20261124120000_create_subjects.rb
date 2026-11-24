class CreateSubjects < ActiveRecord::Migration[8.1]
  def change
    create_table :subjects do |t|
      t.string :key, null: false
      t.string :name, null: false
      t.string :tab_label, null: false, default: ""
      t.string :accusative, null: false, default: ""
      t.string :school_note, null: false, default: ""
      t.jsonb :topics, null: false, default: []
      t.integer :position, null: false, default: 0
      t.boolean :published, null: false, default: true

      t.timestamps
    end
    add_index :subjects, :key, unique: true
    add_index :subjects, :position
  end
end
