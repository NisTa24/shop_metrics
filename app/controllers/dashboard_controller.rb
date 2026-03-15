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
    # For each category, get the top 10 products by total_revenue
    top_products_sql = <<-SQL
      SELECT * FROM (
        SELECT
          p.*,
          c.name AS category_name,
          SUM(oi.quantity * oi.unit_price) AS total_revenue,
          ROW_NUMBER() OVER (PARTITION BY c.name ORDER BY SUM(oi.quantity * oi.unit_price) DESC) AS rank
        FROM products p
        INNER JOIN categories c ON c.id = p.category_id
        INNER JOIN order_items oi ON oi.product_id = p.id
        GROUP BY p.id, c.id, c.name
      ) ranked
      WHERE ranked.rank = 1
      ORDER BY total_revenue DESC
    SQL

    @top_products = Product.find_by_sql(top_products_sql)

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

    @orders_by_status = Order.group(:status).count

    @average_rating = Review.average(:rating)

    @recent_orders = Order.includes([ :customer ]).order(ordered_at: :desc).limit(10)

    @category_revenue = Category.joins(products: :order_items)
                               .select(
                                "categories.id",
                                "categories.name",
                                "SUM(order_items.quantity * order_items.unit_price) AS revenue"
                               )
                               .group("categories.id")
                               .order("revenue DESC")
                               .map { |row| [ row.name, row.revenue ] }.to_h

    @low_stock_products = Product.includes([ :category ]).where("stock_quantity < 10").order("stock_quantity ASC").limit(10)
  end
end
