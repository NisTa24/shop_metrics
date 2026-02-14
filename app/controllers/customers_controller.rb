class CustomersController < ApplicationController
  def index
    # --- UNOPTIMIZED: loads all customers, then computes stats in Ruby with N+1 ---
    @customers = Customer.includes([ :orders ]).order(:name)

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
    @orders = Order.where(customer_id: @customer.id).order(ordered_at: :desc)

    # --- UNOPTIMIZED: calculates all stats in Ruby ---
    @total_spent = @orders.flat_map(&:order_items).sum { |item| item.quantity * item.unit_price }
    @total_orders = @orders.count
    @average_order_value = @total_orders > 0 ? @total_spent / @total_orders : 0

    # --- UNOPTIMIZED: loads all reviews separately ---
    @reviews = Review.where(customer_id: @customer.id)

    # --- UNOPTIMIZED: finds favorite category by loading everything into Ruby ---
    category_spending = {}
    @orders.each do |order|
      order.order_items.each do |item|
        product = Product.find(item.product_id)
        category = Category.find(product.category_id)
        category_spending[category.name] ||= 0
        category_spending[category.name] += item.quantity * item.unit_price
      end
    end
    @favorite_category = category_spending.max_by { |_, v| v }&.first || "N/A"

    # --- UNOPTIMIZED: monthly spending calculated in Ruby ---
    @monthly_spending = @orders.group_by { |o|
      o.ordered_at.strftime("%Y-%m")
    }.transform_values { |orders|
      orders.flat_map(&:order_items).sum { |item| item.quantity * item.unit_price }
    }.sort.last(12).to_h
  end
end
