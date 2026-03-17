class ProductsController < ApplicationController
  def index
    # No eager loading: each product triggers queries for category, reviews, tags
    @products = Product.includes([ :category, :reviews, :tags ]).order(:name)

    if params[:search].present?
      search_term = params[:search].downcase
      @products = @products.where("LOWER(name) LIKE ?", "%#{search_term}%")
    end

    if params[:category_id].present?
      # Safe from SQL injection: .to_i converts any malicious string to an integer (e.g., "1; DROP TABLE--" → 1)
      @products = @products.where(category_id: params[:category_id].to_i)
    end

    case params[:sort]
    when "price_asc"
      @products = @products.reorder(nil).order(price: :asc)
    when "price_desc"
      @products = @products.reorder(nil).order(price: :desc)
    when "rating"
      # Using NULLS LAST explicitly places all NULL values at the end of the result set,
      # regardless of ascending/descending order:
      #     SELECT * FROM products ORDER BY price ASC NULLS LAST;
      @products = @products.reorder(nil).order(
        Arel.sql("(SELECT AVG(rating) FROM reviews WHERE reviews.product_id = products.id) DESC NULLS LAST")
      )
    when "popularity"
      @products = @products.reorder(nil).order(
        Arel.sql("(SELECT SUM(order_items.quantity) FROM order_items WHERE order_items.product_id = products.id) DESC NULLS LAST")
      )
    end

    @categories = Category.all
  end

  def show
    @product = Product.find(params[:id])

    @category = @product.category
    @reviews = @product.reviews.includes([ :customer ]).order(created_at: :desc)
    @tags = @product.tags

    @average_rating = @reviews.average(:rating)
    @total_sold = OrderItem.where(product_id: @product.id).sum(:quantity)
    @total_revenue = OrderItem.where(product_id: @product.id).sum("quantity * unit_price")

    # (done in the view when accessing review.customer)

    @related_products = @category.products.where.not(id: @product.id).includes([ :reviews ]).limit(5)
  end
end
