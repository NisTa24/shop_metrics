class CreateProducts < ActiveRecord::Migration[8.1]
  def change
    create_table :products do |t|
      t.string :name
      t.decimal :price
      t.integer :stock_quantity
      t.bigint :category_id, null: false

      t.timestamps
    end

    add_foreign_key :products, :categories
  end
end
