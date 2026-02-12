class DashboardController < ApplicationController
  def index
    # --- UNOPTIMIZED: Each stat is a separate query ---
    # Total revenue: loads ALL order items into memory and sums in Ruby
    @total_revenue = OrderItem.all.sum { |item| item.quantity * item.unit_price }

    # Total orders
    @total_orders = Order.all.count

    # Total customers
    @total_customers = Customer.all.count

    # Total products
    @total_products = Product.all.count

    # --- UNOPTIMIZED: N+1 to get top 10 products by revenue ---
    # Loads all products, then for each product loads all order_items
    @top_products = Product.all.sort_by { |product|
      product.order_items.sum { |item| item.quantity * item.unit_price }
    }.reverse.first(10)

    # --- UNOPTIMIZED: N+1 to get top 10 customers by spending ---
    # Loads all customers, then for each loads orders, then for each order loads items
    @top_customers = Customer.all.sort_by { |customer|
      customer.orders.flat_map(&:order_items).sum { |item| item.quantity * item.unit_price }
    }.reverse.first(10)

    # --- UNOPTIMIZED: calculates monthly revenue in Ruby instead of SQL ---
    @monthly_revenue = Order.all.group_by { |order|
      order.ordered_at.strftime("%Y-%m")
    }.transform_values { |orders|
      orders.flat_map(&:order_items).sum { |item| item.quantity * item.unit_price }
    }.sort.last(12).to_h

    # --- UNOPTIMIZED: separate queries for each status count ---
    @orders_by_status = {}
    ["pending", "processing", "shipped", "delivered", "cancelled"].each do |status|
      @orders_by_status[status] = Order.where(status: status).count
    end

    # --- UNOPTIMIZED: loads all reviews to compute average ---
    @average_rating = Review.all.map(&:rating).sum.to_f / [Review.count, 1].max

    # --- UNOPTIMIZED: N+1 for recent orders with customer info ---
    @recent_orders = Order.order(ordered_at: :desc).limit(10)

    # --- UNOPTIMIZED: category revenue calculated in Ruby with N+1 ---
    @category_revenue = Category.all.map { |category|
      revenue = category.products.flat_map(&:order_items).sum { |item| item.quantity * item.unit_price }
      [category.name, revenue]
    }.sort_by { |_, revenue| -revenue }

    # --- UNOPTIMIZED: low stock products loaded and filtered in Ruby ---
    @low_stock_products = Product.all.select { |p| p.stock_quantity < 10 }.sort_by(&:stock_quantity).first(10)
  end
end
