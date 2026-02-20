class ReportsController < ApplicationController
  def index
  end

  def sales
    # --- UNOPTIMIZED: loads ALL orders and items, groups/sums in Ruby ---
    # Equivalent SQL:
    # SELECT
    #   DATE(ordered_at) AS date,
    #   COUNT(DISTINCT orders.id) AS count,
    #   SUM(order_items.quantity * order_items.unit_price) AS revenue
    # FROM orders
    # JOIN order_items ON order_items.order_id = orders.id
    # GROUP BY DATE(ordered_at)
    # ORDER BY DATE(ordered_at) DESC
    @daily_sales = Order.joins(:order_items)
                        .group("DATE(ordered_at)")
                        .order("DATE(ordered_at) DESC")
                        .limit(30)
                        .select(
                          "DATE(ordered_at) AS date",
                          "COUNT(DISTINCT orders.id) AS count",
                          "SUM(order_items.quantity * order_items.unit_price) AS revenue"
                        )

    # --- UNOPTIMIZED: top selling products computed in Ruby with N+1 ---
    @top_selling = Product.joins(:order_items)
                          .includes([ :category ])
                          .select(
                            "products.*",
                            "SUM(order_items.quantity) AS quantity",
                            "SUM(order_items.quantity * order_items.unit_price) AS revenue"
                          )
                          .group("products.id")
                          .order("revenue DESC")
                          .limit(20)
  end

  def customers
    # --- UNOPTIMIZED: customer report with heavy N+1 ---
    # Equivalent SQL:
    # SELECT
    #   customers.*,
    #   COUNT(DISTINCT orders.id) AS total_orders,
    #   SUM(order_items.quantity * order_items.unit_price) AS total_spent,
    #   SUM(order_items.quantity) AS total_items,
    #   MAX(orders.ordered_at) AS last_order,
    #   SUM(order_items.quantity * order_items.unit_price) / COUNT(DISTINCT orders.id) AS average_order
    # FROM customers
    # JOIN orders ON orders.customer_id = customers.id
    # JOIN order_items ON order_items.order_id = orders.id
    # GROUP BY customers.id
    # ORDER BY total_spent DESC;
    @customer_stats = Customer.joins(orders: :order_items)
                              .select(
                                "customers.*",
                                "COUNT(DISTINCT orders.id) AS total_orders",
                                "SUM(order_items.quantity * order_items.unit_price) AS total_spent",
                                "SUM(order_items.quantity) AS total_items",
                                "MAX(orders.ordered_at) AS last_order",
                                "SUM(order_items.quantity * order_items.unit_price) / COUNT(DISTINCT orders.id) AS average_order"
                              )
                              .group("customers.id")
                              .order("total_spent DESC")

    # --- UNOPTIMIZED: customer geography stats in Ruby ---
    # Equivalent SQL query:
    # SELECT country, COUNT(*) AS count
    # FROM customers
    # GROUP BY country
    # ORDER BY count DESC;
    @customers_by_country = Customer.group(:country).order("count_all DESC").count

    @customers_by_city = Customer.group(:city).order("count_all DESC").limit(10).count
  end

  def inventory
    # --- UNOPTIMIZED: loads all products and computes stats in Ruby with N+1 ---
    @inventory_stats = Product.all.map { |product|
      total_sold = product.order_items.sum(&:quantity)
      revenue = product.order_items.sum { |item| item.quantity * item.unit_price }
      review_count = product.reviews.count
      avg_rating = product.reviews.map(&:rating).sum.to_f / [ review_count, 1 ].max
      {
        product: product,
        category: product.category.name,
        stock: product.stock_quantity,
        sold: total_sold,
        revenue: revenue,
        review_count: review_count,
        avg_rating: avg_rating.round(1)
      }
    }

    # --- UNOPTIMIZED: sorting in Ruby ---
    case params[:sort]
    when "stock_asc"
      @inventory_stats.sort_by! { |s| s[:stock] }
    when "sold_desc"
      @inventory_stats.sort_by! { |s| -s[:sold] }
    when "revenue_desc"
      @inventory_stats.sort_by! { |s| -s[:revenue] }
    else
      @inventory_stats.sort_by! { |s| s[:product].name }
    end

    # --- UNOPTIMIZED: out of stock separate query ---
    @out_of_stock = Product.all.select { |p| p.stock_quantity == 0 }
    @low_stock = Product.all.select { |p| p.stock_quantity.between?(1, 9) }
  end
end
