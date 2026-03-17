# Database Index TODO

Analysis of all filtering, joining, sorting, and grouping queries across the application.
The current schema has **zero indexes** beyond primary keys — every foreign key, filter column,
and sort column is unindexed.

---

## Priority 1: Foreign Key Indexes (Critical)

Every JOIN, `belongs_to` lookup, and eager load hits these columns. Without indexes,
PostgreSQL does full sequential scans on every association query.

### 1. `order_items.order_id`
- [ ] `add_index :order_items, :order_id`
- **Used by:** `Order.joins(:order_items)` in dashboard, reports/sales, reports/customers,
  customers#show; subquery in orders#index (sort by total); `@order.order_items` in orders#show

### 2. `order_items.product_id`
- [ ] `add_index :order_items, :product_id`
- **Used by:** `Product.joins(:order_items)` in dashboard, reports/sales, reports/inventory;
  `OrderItem.where(product_id:)` in products#show; subqueries for popularity sort and inventory revenue;
  `OrderItem.joins(:product)` in categories#show

### 3. `orders.customer_id`
- [ ] `add_index :orders, :customer_id`
- **Used by:** `Customer.joins(orders:)` in dashboard, reports/customers;
  `@customer.orders` in customers#show; subquery for spending sort in customers#index;
  favorite_category query in customers#show

### 4. `products.category_id`
- [ ] `add_index :products, :category_id`
- **Used by:** `where(category_id:)` filter in products#index;
  `@category.products` in categories#show; `Category.joins(products:)` in dashboard;
  `where(products: { category_id: })` in categories#show

### 5. `reviews.product_id`
- [ ] `add_index :reviews, :product_id`
- **Used by:** `@product.reviews` in products#show; subquery for rating sort in products#index;
  `Product.joins(:reviews)` in reports/inventory;
  `Review.joins(:product).where(category_id:)` in categories#show

### 6. `reviews.customer_id`
- [ ] `add_index :reviews, :customer_id`
- **Used by:** `@customer.reviews` in customers#show;
  `@reviews.includes(:customer)` in products#show

### 7. `product_tags.product_id`
- [ ] `add_index :product_tags, :product_id`
- **Used by:** `Product.includes(:tags)` via `has_many :product_tags` in products#index

### 8. `product_tags.tag_id`
- [ ] `add_index :product_tags, :tag_id`
- **Used by:** through association for tag lookups

---

## Priority 2: Filter & WHERE Clause Indexes

These columns appear in `WHERE` conditions from user-facing filters.

### 9. `orders.status`
- [ ] `add_index :orders, :status`
- **Used by:** `where(status:)` filter in orders#index;
  `Order.group(:status).count` in dashboard

### 10. `orders.ordered_at`
- [ ] `add_index :orders, :ordered_at`
- **Used by:** `order(ordered_at: :desc)` default sort in orders#index;
  date range filters `where(ordered_at: start_date..)` and `where(ordered_at: ..end_date)` in orders#index;
  `order(ordered_at: :desc).limit(10)` for recent orders in dashboard;
  `where("ordered_at >= ?", 12.months.ago)` in customers#show;
  `GROUP BY DATE(ordered_at)` in reports/sales

### 11. `products.stock_quantity`
- [ ] `add_index :products, :stock_quantity`
- **Used by:** `where("stock_quantity < 10")` in dashboard;
  `where(stock_quantity: 0)` and `where(stock_quantity: 1..9)` in reports/inventory;
  `order("stock_quantity ASC")` sort in reports/inventory

### 12. `products.price`
- [ ] `add_index :products, :price`
- **Used by:** `order(price: :asc)` and `order(price: :desc)` sort in products#index

---

## Priority 3: Search & Text Indexes

These support `LIKE` search queries. A standard B-tree index won't help `LIKE '%term%'`
(leading wildcard), but a `pg_trgm` GIN index will.

### 13. `products.name` (trigram)
- [ ] `add_index :products, :name, using: :gin, opclass: :gin_trgm_ops` (requires `pg_trgm` extension)
- **Also supports:** `order(:name)` default sort in products#index
- **Used by:** `where("LOWER(name) LIKE ?", "%#{search_term}%")` in products#index
- **Alternative (B-tree only):** `add_index :products, :name` — helps with sorting but NOT with `%term%` searches

### 14. `customers.name` (trigram)
- [ ] `add_index :customers, :name, using: :gin, opclass: :gin_trgm_ops` (requires `pg_trgm` extension)
- **Also supports:** `order(:name)` default sort in customers#index
- **Used by:** `where("LOWER(name) LIKE ?", "%#{search_term}%")` in customers#index
- **Alternative (B-tree only):** `add_index :customers, :name` — helps with sorting but NOT with `%term%` searches

---

## Priority 4: Grouping & Aggregation Indexes

These columns appear in `GROUP BY` clauses for reports.

### 15. `customers.country`
- [ ] `add_index :customers, :country`
- **Used by:** `Customer.group(:country).count` in reports/customers

### 16. `customers.city`
- [ ] `add_index :customers, :city`
- **Used by:** `Customer.group(:city).count.limit(10)` in reports/customers

---

## Priority 5: Composite Indexes (Upgrade Opportunities)

These replace single-column indexes above when two columns are frequently queried together.
A composite index covers both the multi-column case AND the leftmost-column-only case.

### 17. `product_tags(product_id, tag_id)` — unique composite
- [ ] `add_index :product_tags, [:product_id, :tag_id], unique: true`
- **Replaces:** single indexes #7 and #8 (covers `product_id` lookups as leftmost column;
  add a separate `tag_id` index only if tag-to-products lookups are needed)
- **Used by:** join table for many-to-many; uniqueness ensures no duplicate tagging

### 18. `orders(customer_id, ordered_at)` — composite
- [ ] `add_index :orders, [:customer_id, :ordered_at]`
- **Replaces:** single index #3 on `orders.customer_id`
- **Used by:** `@customer.orders.order(ordered_at: :desc)` in customers#show;
  monthly spending query with `WHERE customer_id = ? AND ordered_at >= ?`;
  customers#index "recent" sort `joins(:orders).order("orders.ordered_at DESC")`

### 19. `orders(status, ordered_at)` — composite
- [ ] `add_index :orders, [:status, :ordered_at]`
- **Replaces:** single index #9 on `orders.status`
- **Used by:** orders#index when filtering by status AND sorting/ranging by date simultaneously

### 20. `order_items(order_id, product_id)` — composite covering
- [ ] `add_index :order_items, [:order_id, :product_id]`
- **Replaces:** single index #1 on `order_items.order_id`
- **Used by:** all JOIN queries on order_items which typically also reference product_id;
  `SUM(quantity * unit_price)` aggregations grouped by order or product

---

## Summary: Recommended Migration

If using composite indexes from Priority 5, the final set of indexes is:

| # | Table | Column(s) | Type | Replaces |
|---|-------|-----------|------|----------|
| 1 | `order_items` | `[:order_id, :product_id]` | B-tree composite | #1 single |
| 2 | `order_items` | `product_id` | B-tree | — |
| 3 | `orders` | `[:customer_id, :ordered_at]` | B-tree composite | #3 single |
| 4 | `orders` | `[:status, :ordered_at]` | B-tree composite | #9 single |
| 5 | `orders` | `ordered_at` | B-tree | — |
| 6 | `products` | `category_id` | B-tree | — |
| 7 | `products` | `stock_quantity` | B-tree | — |
| 8 | `products` | `price` | B-tree | — |
| 9 | `products` | `name` | GIN (pg_trgm) or B-tree | — |
| 10 | `customers` | `name` | GIN (pg_trgm) or B-tree | — |
| 11 | `customers` | `country` | B-tree | — |
| 12 | `customers` | `city` | B-tree | — |
| 13 | `reviews` | `product_id` | B-tree | — |
| 14 | `reviews` | `customer_id` | B-tree | — |
| 15 | `product_tags` | `[:product_id, :tag_id]` | B-tree unique | #7, #8 |
| 16 | `product_tags` | `tag_id` | B-tree | reverse lookups |
