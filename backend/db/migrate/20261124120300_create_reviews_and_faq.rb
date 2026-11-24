class CreateReviewsAndFaq < ActiveRecord::Migration[8.1]
  def change
    create_table :reviews do |t|
      t.string :author_name, null: false
      t.string :author_caption, null: false, default: ""
      t.text :body, null: false
      t.integer :rating, null: false, default: 5
      t.boolean :example, null: false, default: false
      t.integer :position, null: false, default: 0
      t.boolean :published, null: false, default: true

      t.timestamps
    end
    add_index :reviews, :position

    create_table :faq_items do |t|
      t.string :question, null: false
      t.text :answer, null: false
      t.integer :position, null: false, default: 0
      t.boolean :published, null: false, default: true

      t.timestamps
    end
    add_index :faq_items, :position
  end
end
