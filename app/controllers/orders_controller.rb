class OrdersController < ApplicationController
  def index
    # --- UNOPTIMIZED: N+1 for customer and order_items on every order ---
    @orders = Order.all.order(ordered_at: :desc)

    # --- UNOPTIMIZED: status filter in Ruby ---
    if params[:status].present?
      @orders = @orders.select { |o| o.status == params[:status] }
    end

    # --- UNOPTIMIZED: date range filter loads all then filters in Ruby ---
    if params[:start_date].present?
      start_date = Date.parse(params[:start_date])
      @orders = @orders.select { |o| o.ordered_at >= start_date.beginning_of_day }
    end
    if params[:end_date].present?
      end_date = Date.parse(params[:end_date])
      @orders = @orders.select { |o| o.ordered_at <= end_date.end_of_day }
    end

    # --- UNOPTIMIZED: sorting by total computed in Ruby ---
    if params[:sort] == "total"
      @orders = @orders.sort_by { |o|
        o.order_items.sum { |item| item.quantity * item.unit_price }
      }.reverse
    end
  end

  def show
    @order = Order.find(params[:id])

    # --- UNOPTIMIZED: separate query for customer ---
    @customer = Customer.find(@order.customer_id)

    # --- UNOPTIMIZED: N+1 for product on each order item ---
    @order_items = OrderItem.where(order_id: @order.id)

    # --- UNOPTIMIZED: total calculated in Ruby ---
    @order_total = @order_items.map { |item| item.quantity * item.unit_price }.sum
  end
end
