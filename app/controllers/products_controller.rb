class ProductsController < ApplicationController
  def index
    # --- UNOPTIMIZED: N+1 for category, reviews, and tags ---
    # No eager loading: each product triggers queries for category, reviews, tags
    @products = Product.all.order(:name)

    # --- UNOPTIMIZED: search using Ruby select instead of SQL WHERE ---
    if params[:search].present?
      search_term = params[:search].downcase
      @products = @products.select { |p| p.name.downcase.include?(search_term) }
    end

    # --- UNOPTIMIZED: category filter loads all then filters in Ruby ---
    if params[:category_id].present?
      @products = @products.select { |p| p.category_id == params[:category_id].to_i }
    end

    # --- UNOPTIMIZED: sorting by computed values done in Ruby ---
    case params[:sort]
    when "price_asc"
      @products = @products.sort_by(&:price)
    when "price_desc"
      @products = @products.sort_by(&:price).reverse
    when "rating"
      @products = @products.sort_by { |p| p.reviews.map(&:rating).sum.to_f / [p.reviews.size, 1].max }.reverse
    when "popularity"
      @products = @products.sort_by { |p| p.order_items.sum(&:quantity) }.reverse
    end

    @categories = Category.all
  end

  def show
    @product = Product.find(params[:id])

    # --- UNOPTIMIZED: separate queries for each piece of data ---
    @category = Category.find(@product.category_id)
    @reviews = Review.where(product_id: @product.id).order(created_at: :desc)
    @tags = @product.product_tags.map { |pt| Tag.find(pt.tag_id) }

    # --- UNOPTIMIZED: calculates stats in Ruby ---
    @average_rating = @reviews.map(&:rating).sum.to_f / [@reviews.size, 1].max
    @total_sold = OrderItem.where(product_id: @product.id).map(&:quantity).sum
    @total_revenue = OrderItem.where(product_id: @product.id).map { |item| item.quantity * item.unit_price }.sum

    # --- UNOPTIMIZED: N+1 loading customer for each review ---
    # (done in the view when accessing review.customer)

    # --- UNOPTIMIZED: related products loaded via Ruby ---
    @related_products = Product.where(category_id: @product.category_id).reject { |p| p.id == @product.id }.first(5)
  end
end
