class AddIndexes < ActiveRecord::Migration[8.1]
  def change
    # indexes for eager loading and lookup
    add_index :order_items, :order_id
    add_index :order_items, :product_id
    add_index :orders, :customer_id
    add_index :products, :category_id
    add_index :reviews, :product_id
    add_index :reviews, :customer_id
    add_index :product_tags, :product_id
    add_index :product_tags, :tag_id

    # indexes for filtering
    # Note: not using index seems to be faster. With index, a bitmap was created, which maybe was
    # the reason for taking a bit longer
    add_index :orders, :status
    add_index :orders, :ordered_at
    add_index :products, :stock_quantity
    add_index :products, :price

    # indexes for grouping
    # postgres still decided to do a sequential scan after adding this.
    add_index :customers, :country
    add_index :customers, :city

    add_index :product_tags, [ :product_id, :tag_id ], unique: true
    add_index :orders, [ :customer_id, :ordered_at ]

    # used in:
    # @orders = Order.includes([ :order_items, :customer ]).order(ordered_at: :desc)
    # @orders = @orders.where(status: params[:status]) if params[:status].present?
    add_index :orders, [ :status, :ordered_at ]

    # used in:
    # @orders = @orders.reorder(nil).order(
    #    Arel.sql("(SELECT SUM(quantity * unit_price) FROM order_items WHERE order_items.order_id = orders.id) DESC NULLS LAST")
    #  )
    add_index :order_items, [ :order_id, :product_id ]
  end
end
