class DashboardController < ApplicationController
  def index
    # Total revenue: loads ALL order items into memory and sums in Ruby
    @total_revenue = OrderItem.sum("quantity * unit_price")

    # Total orders
    @total_orders = Order.all.count

    # Total customers
    @total_customers = Customer.all.count

    # Total products
    @total_products = Product.all.count

    # Loads all products, then for each product loads all order_items
    @top_products = Product.joins(:order_items)
                          .order(Arel.sql("SUM(order_items.quantity * order_items.unit_price) DESC"))
                          .group("products.id")
                          .limit(10)

    # Loads all customers, then for each loads orders, then for each order loads items
    @top_customers = Customer.joins(orders: :order_items)
                            .select(
                              "customers.*",
                              "SUM(order_items.quantity * order_items.unit_price) AS total_spent"
                            )
                            .group("customers.id")
                            .order("total_spent DESC")
                            .limit(10)

    @monthly_revenue = Order.joins(:order_items)
                           .select(
                              Arel.sql("TO_CHAR(ordered_at, 'YYYY-MM') AS date"),
                              "SUM(order_items.quantity * order_items.unit_price) AS total_revenue"
                            )
                           .group("date")
                           .order("date ASC")
                           .limit(12)
                           .map { |row| [ row.date, row.total_revenue.to_f ] }.to_h

    # --- UNOPTIMIZED: separate queries for each status count ---
    @orders_by_status = {}
    [ "pending", "processing", "shipped", "delivered", "cancelled" ].each do |status|
      @orders_by_status[status] = Order.where(status: status).count
    end

    # --- UNOPTIMIZED: loads all reviews to compute average ---
    @average_rating = Review.all.map(&:rating).sum.to_f / [ Review.count, 1 ].max

    # --- UNOPTIMIZED: N+1 for recent orders with customer info ---
    @recent_orders = Order.order(ordered_at: :desc).limit(10)

    # --- UNOPTIMIZED: category revenue calculated in Ruby with N+1 ---
    @category_revenue = Category.all.map { |category|
      revenue = category.products.flat_map(&:order_items).sum { |item| item.quantity * item.unit_price }
      [ category.name, revenue ]
    }.sort_by { |_, revenue| -revenue }

    @low_stock_products = Product.where("stock_quantity < 10").order("stock_quantity ASC").limit(10)
  end
end
