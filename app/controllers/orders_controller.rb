class OrdersController < ApplicationController
  def index
    # @orders = Order.all.order(ordered_at: :desc)
    @orders = Order.includes([ :order_items, :customer ]).order(ordered_at: :desc)

    @orders = @orders.where(status: params[:status]) if params[:status].present?

    if params[:start_date].present?
      start_date = Date.parse(params[:start_date])
      @orders = @orders.where(ordered_at: start_date.beginning_of_day..)
    end
    if params[:end_date].present?
      end_date = Date.parse(params[:end_date])
      @orders = @orders.where(ordered_at: ..end_date.end_of_day)
    end

    if params[:sort] == "total"
      @orders = @orders.reorder(nil).order(
        Arel.sql("(SELECT SUM(quantity * unit_price) FROM order_items WHERE order_items.order_id = orders.id) DESC NULLS LAST")
      )
    end
  end

  def show
    @order = Order.find(params[:id])

    @customer = @order.customer

    @order_items = @order.order_items.includes([ :product ])

    @order_total = @order_items.sum("quantity * unit_price")
  end
end
