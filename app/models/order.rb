class Order < ApplicationRecord
  belongs_to :customer, counter_cache: true
  has_many :order_items
end
