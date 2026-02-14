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
    @customer_stats = Customer.all.map { |customer|
      orders = customer.orders
      items = orders.flat_map(&:order_items)
      total_spent = items.sum { |item| item.quantity * item.unit_price }
      {
        customer: customer,
        total_orders: orders.size,
        total_spent: total_spent,
        average_order: orders.size > 0 ? total_spent / orders.size : 0,
        last_order: orders.map(&:ordered_at).max,
        total_items: items.sum(&:quantity)
      }
    }.sort_by { |s| -s[:total_spent] }

    # --- UNOPTIMIZED: customer geography stats in Ruby ---
    @customers_by_country = Customer.all.group_by(&:country).transform_values(&:count).sort_by { |_, v| -v }
    @customers_by_city = Customer.all.group_by(&:city).transform_values(&:count).sort_by { |_, v| -v }.first(10)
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
