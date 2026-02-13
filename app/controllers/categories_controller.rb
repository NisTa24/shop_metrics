class CategoriesController < ApplicationController
  def index
    # --- UNOPTIMIZED: N+1 for products count and revenue per category ---
    @categories = Category.includes(products: [ :reviews, :order_items ]).order(:name)
  end

  def show
    @category = Category.find(params[:id])

    # --- UNOPTIMIZED: N+1 loading products with their reviews and order_items ---
    @products = Product.where(category_id: @category.id)

    # --- UNOPTIMIZED: category stats computed in Ruby ---
    @total_products = @products.count
    @total_revenue = @products.flat_map(&:order_items).sum { |item| item.quantity * item.unit_price }
    @average_price = @products.map(&:price).sum / [ @total_products, 1 ].max
    @average_rating = @products.flat_map(&:reviews).map(&:rating).sum.to_f / [ @products.flat_map(&:reviews).size, 1 ].max
  end
end
