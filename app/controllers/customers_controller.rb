class CustomersController < ApplicationController
  def index
    # --- UNOPTIMIZED: loads all customers, then computes stats in Ruby with N+1 ---
    @customers = Customer.includes(orders: [ :order_items ]).order(:name)

    # --- UNOPTIMIZED: search in Ruby ---
    if params[:search].present?
      search_term = params[:search].downcase
      @customers = @customers.where("LOWER(name) LIKE ?", "%#{search_term}%")
    end

    # --- UNOPTIMIZED: sorting by computed values in Ruby with N+1 ---
    case params[:sort]
    when "spending"
      # This query is equilvalent to:
      # SELECT customers.*, (
      #   SELECT SUM(order_items.quantity * order_items.unit_price)
      #   FROM orders
      #   INNER JOIN order_items ON order_items.order_id = orders.id
      #   WHERE orders.customer_id = customers.id
      # ) AS total_spending
      # FROM customers;
      #
      # Couldn't come up with a simpler solution
      @customers = @customers.reorder(nil)
                             .select(
                              "customers.*, (
                                SELECT SUM(order_items.quantity * order_items.unit_price)
                                FROM orders
                                INNER JOIN order_items ON order_items.order_id = orders.id
                                WHERE orders.customer_id = customers.id
                              ) AS total_spending"
                             )
                             .order("total_spending DESC NULLS LAST")
    when "orders"
      @customers = @customers.reorder(nil).order(orders_count: :desc)
    when "recent"
      @customers = @customers.reorder(nil).joins(:orders).order("orders.ordered_at DESC")
    end
  end

  def show
    @customer = Customer.find(params[:id])

    # --- UNOPTIMIZED: N+1 for orders and their items ---
    @orders = @customer.orders.includes([ :order_items ]).order(ordered_at: :desc)

    # --- UNOPTIMIZED: calculates all stats in Ruby ---
    @total_spent = @orders.joins(:order_items).sum("order_items.quantity * order_items.unit_price")
    @total_orders = @orders.count
    @average_order_value = @total_orders > 0 ? @total_spent / @total_orders : 0

    # --- UNOPTIMIZED: loads all reviews separately ---
    @reviews = @customer.reviews

    # --- UNOPTIMIZED: finds favorite category by loading everything into Ruby ---
    # Equivalent SQL query:
    # SELECT categories.name FROM categories
    #   INNER JOIN products ON products.category_id = categories.id
    #   INNER JOIN order_items ON order_items.product_id = products.id
    #   INNER JOIN orders ON orders.id = order_items.order_id
    # WHERE
    #   orders.customer_id = ?
    # GROUP BY categories.name
    # ORDER BY SUM(order_items.quantity * order_items.unit_price) DESC
    # LIMIT 1
    @favorite_category = Category.joins(products: { order_items: :order })
                                 .where(orders: { customer_id: @customer.id })
                                 .group("categories.name")
                                 .order(Arel.sql("SUM(order_items.quantity * order_items.unit_price) DESC"))
                                 .limit(1)
                                 .pick("categories.name") || "N/A"

    # --- UNOPTIMIZED: monthly spending calculated in Ruby ---
    # Equivalent SQL query:
    # SELECT TO_CHAR(orders.ordered_at, 'YYYY-MM') AS month,
    # SUM(order_items.quantity * order_items.unit_price) AS total_spending
    # FROM orders
    # INNER JOIN order_items ON order_items.order_id = orders.id
    # WHERE orders.customer_id = ?
    #   AND orders.ordered_at >= DATE_TRUNC('month', CURRENT_DATE - INTERVAL '12 months')
    # GROUP BY TO_CHAR(orders.ordered_at, 'YYYY-MM')
    # ORDER BY month;
    @monthly_spending = @customer.orders.joins(:order_items)
                               .where("ordered_at >= ?", 12.months.ago.beginning_of_month)
                               .group(Arel.sql("TO_CHAR(ordered_at, 'YYYY-MM')"))
                               .order(Arel.sql("TO_CHAR(ordered_at, 'YYYY-MM')"))
                               .sum(Arel.sql("order_items.quantity * order_items.unit_price"))
  end
end
