# ShopMetrics - Database Query Optimization Exercise

An e-commerce analytics dashboard built with Rails 8.1 and PostgreSQL. This application is **intentionally built with unoptimized database queries** to serve as a hands-on exercise for learning and practicing query optimization techniques.

## The App

ShopMetrics is a read-only analytics platform for a fictional e-commerce store. It provides dashboards, product listings, customer profiles, order management, and detailed reports — all powered by queries that are deliberately inefficient.

## Tech Stack

- Ruby on Rails 8.1
- PostgreSQL 17
- No JavaScript framework (server-rendered HTML)

## Setup

```bash
bin/rails db:create
bin/rails db:migrate
bin/rails db:seed
bin/rails server
```

Visit `http://localhost:3000`

## Data Model

```
Category (10)
  └── Product (200) ──── ProductTag ──── Tag (10)
        ├── OrderItem (2,978)
        └── Review (663)

Customer (200)
  └── Order (1,000)
        └── OrderItem (2,978)
```

**Tables:** `categories`, `products`, `customers`, `orders`, `order_items`, `reviews`, `tags`, `product_tags`

## Pages

| Page | Route | Description |
|------|-------|-------------|
| Dashboard | `GET /` | KPIs, top products/customers, monthly revenue, order status, category revenue, low stock alerts |
| Products | `GET /products` | Full product listing with search, category filter, sort by price/rating/popularity |
| Product Detail | `GET /products/:id` | Stats, reviews, tags, related products |
| Customers | `GET /customers` | Customer list with search, sort by spending/orders/recency |
| Customer Detail | `GET /customers/:id` | Spending stats, favorite category, monthly spending, order history |
| Orders | `GET /orders` | Order list with status/date filters, sort by total |
| Order Detail | `GET /orders/:id` | Order items with product details |
| Categories | `GET /categories` | Category list with product counts, revenue, avg rating |
| Category Detail | `GET /categories/:id` | Category stats and product listing |
| Sales Report | `GET /reports/sales` | Daily sales (30 days), top 20 products by revenue |
| Customer Report | `GET /reports/customers` | Customer spending rankings, geography breakdown |
| Inventory Report | `GET /reports/inventory` | Stock levels, sold quantities, out-of-stock alerts |

## Optimization Problems to Solve

Every controller and view in this app has intentional performance issues. Here is a catalog of what to look for and fix.

### 1. N+1 Queries

The most prevalent issue. Found on nearly every page.

- **Dashboard** (`app/controllers/dashboard_controller.rb`): Top products load all products then query `order_items` for each one. Top customers load all customers, then `orders` for each, then `order_items` for each order.
- **Products index** (`app/controllers/products_controller.rb`): Each product row triggers individual queries for `category`, `reviews`, and `tags`.
- **Product show**: Each review triggers a query for `customer`. Tags are loaded one-by-one via `Tag.find`.
- **Customers index**: Each customer row queries `orders`, then `order_items` for each order.
- **Customer show**: The "favorite category" computation does `Product.find` and `Category.find` inside a loop.
- **Orders index/show**: Each order triggers queries for `customer`, `order_items`, and `product`.
- **Categories index**: Each category loads `products`, then `order_items` and `reviews` per product.
- **All report pages**: Massive N+1 chains across products, orders, items.

**Hint:** Look into `includes`, `eager_load`, `preload`, and `joins`.

### 2. Ruby-Level Computation Instead of SQL

Many calculations are done by loading records into Ruby and using `.map`, `.sum`, `.select`, `.sort_by`, etc., instead of using SQL aggregations.

- **Dashboard**: `OrderItem.all.sum { |item| item.quantity * item.unit_price }` loads every order item into memory.
- **Dashboard**: Monthly revenue groups all orders in Ruby, then sums their items in Ruby.
- **Products index**: Search uses `@products.select { |p| p.name.downcase.include?(term) }` instead of SQL `WHERE`.
- **Products index**: Category filtering and sorting by rating/popularity loads all records first.
- **Customers index**: Search, sorting by spending/orders — all done in Ruby.
- **Orders index**: Status filter, date range filter, and total sorting all work on in-memory arrays.
- **Reports**: All stats (daily sales, customer rankings, inventory) are computed entirely in Ruby.

**Hint:** Use `SUM()`, `COUNT()`, `AVG()`, `GROUP BY`, `WHERE`, `ORDER BY` at the SQL level. Consider `select`, `group`, `having`, `order`, `pluck`.

### 3. Missing Database Indexes

There are **zero indexes** on any column except primary keys. Foreign keys, status columns, date columns, and text search columns all lack indexes.

Key columns that need indexes:
- `products.category_id`
- `orders.customer_id`
- `orders.status`
- `orders.ordered_at`
- `order_items.order_id`
- `order_items.product_id`
- `reviews.product_id`
- `reviews.customer_id`
- `product_tags.product_id`
- `product_tags.tag_id`
- `customers.email`

**Hint:** Create a migration to add indexes. Consider composite indexes where appropriate.

### 4. Redundant and Duplicate Queries

- **Dashboard**: `Review.count` is called separately from `Review.all.map(&:rating)`.
- **Dashboard**: Orders by status runs 5 separate `COUNT` queries instead of one `GROUP BY`.
- **Categories index view**: `category.products` is called multiple times per row (for count, avg price, revenue, rating).
- **Customer show**: `@orders` is loaded and then `order_items` are re-queried in the view.

**Hint:** Combine queries, cache intermediate results, use `GROUP BY` with multiple aggregates.

### 5. Loading Entire Tables

- **Dashboard**: `Product.all`, `Customer.all`, `OrderItem.all` are loaded entirely.
- **Reports**: `Product.all`, `Customer.all`, `Order.all` loaded into memory.
- **Inventory report**: `Product.all` is loaded three separate times (for stats, out-of-stock, low-stock).

**Hint:** Use scoped queries, `limit`, pagination, and database-level filtering.

### 6. Sorting and Filtering in Ruby

- **Products index**: Sort by rating computes avg rating for every product in Ruby.
- **Customers index**: Sort by spending traverses the entire order/item chain per customer.
- **Orders index**: Date filtering loads all orders then filters with `.select`.

**Hint:** Move sorting and filtering to SQL with `ORDER BY`, `WHERE`, subqueries, or `LEFT JOIN` with aggregates.

## Suggested Approach

1. **Enable query logging.** Add `ActiveRecord::Base.logger = Logger.new(STDOUT)` in the console or watch `log/development.log`.
2. **Install the `bullet` gem** to automatically detect N+1 queries.
3. **Use `EXPLAIN ANALYZE`** in the Rails console to understand query plans.
4. **Tackle one page at a time.** Start with the Dashboard — it has the most issues.
5. **Measure before and after.** Count the number of queries and the response time for each page.
6. **Add indexes via migrations.** Run `EXPLAIN` to verify indexes are being used.

## Tools You Might Find Useful

- [`bullet`](https://github.com/flyerhzm/bullet) — N+1 query detection
- [`rack-mini-profiler`](https://github.com/MiniProfiler/rack-mini-profiler) — Per-request profiling
- [`pg_stat_statements`](https://www.postgresql.org/docs/current/pgstatstatements.html) — PostgreSQL query stats
- `ActiveRecord::Base.connection.execute("EXPLAIN ANALYZE ...")` — Query plan analysis
- `ActiveSupport::Notifications` — Subscribe to `sql.active_record` for custom logging

## File Reference

| File | What to Optimize |
|------|-----------------|
| `app/controllers/dashboard_controller.rb` | N+1 queries, Ruby-level sums, full table loads, redundant queries |
| `app/controllers/products_controller.rb` | N+1 on category/reviews/tags, Ruby search/filter/sort |
| `app/controllers/customers_controller.rb` | N+1 on orders/items, Ruby search/sort, loop with `Product.find`/`Category.find` |
| `app/controllers/orders_controller.rb` | N+1 on customer/items, Ruby date filter/status filter/sort |
| `app/controllers/categories_controller.rb` | N+1 on products/items/reviews, Ruby aggregations |
| `app/controllers/reports_controller.rb` | Full table loads, massive N+1 chains, all computation in Ruby |
| `app/views/dashboard/index.html.erb` | Re-queries associations already computed in controller |
| `app/views/products/index.html.erb` | N+1 on category, reviews, tags per row |
| `app/views/customers/index.html.erb` | N+1 on orders/items per row |
| `app/views/orders/index.html.erb` | N+1 on customer/items per row |
| `app/views/categories/index.html.erb` | Multiple N+1 chains per category row |
| `db/migrate/*` | No indexes on any foreign key or commonly queried column |
