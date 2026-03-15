class CategoriesController < ApplicationController
  def index
    @categories = Category.includes(products: [ :reviews, :order_items ]).order(:name)
  end

  def show
    @category = Category.find(params[:id])

    @products = @category.products.includes([ :reviews, :order_items ])

    @total_products = @products.count
    @total_revenue = OrderItem.joins(:product)
                              .where(products: { category_id: @category.id })
                              .sum("order_items.quantity * order_items.unit_price")

    @average_price = @category.products.average(:price)
    @average_rating = Review.joins(:product)
                            .where(products: { category_id: @category.id })
                            .average("reviews.rating")
  end
end
