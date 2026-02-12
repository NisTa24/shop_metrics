class CreateOrderItems < ActiveRecord::Migration[8.1]
  def change
    create_table :order_items do |t|
      t.bigint :order_id, null: false
      t.bigint :product_id, null: false
      t.integer :quantity
      t.decimal :unit_price

      t.timestamps
    end

    add_foreign_key :order_items, :orders
    add_foreign_key :order_items, :products
  end
end
