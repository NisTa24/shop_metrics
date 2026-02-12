Rails.application.routes.draw do
  root "dashboard#index"

  resources :products, only: [:index, :show]
  resources :customers, only: [:index, :show]
  resources :orders, only: [:index, :show]
  resources :categories, only: [:index, :show]

  get "reports" => "reports#index"
  get "reports/sales" => "reports#sales"
  get "reports/customers" => "reports#customers"
  get "reports/inventory" => "reports#inventory"

  get "up" => "rails/health#show", as: :rails_health_check
end
