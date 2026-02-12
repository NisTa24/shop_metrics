class CreateReviews < ActiveRecord::Migration[8.1]
  def change
    create_table :reviews do |t|
      t.bigint :product_id, null: false
      t.bigint :customer_id, null: false
      t.integer :rating
      t.text :comment

      t.timestamps
    end

    add_foreign_key :reviews, :products
    add_foreign_key :reviews, :customers
  end
end
