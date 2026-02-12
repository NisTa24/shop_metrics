class CreateOrders < ActiveRecord::Migration[8.1]
  def change
    create_table :orders do |t|
      t.bigint :customer_id, null: false
      t.string :status
      t.datetime :ordered_at

      t.timestamps
    end

    add_foreign_key :orders, :customers
  end
end
