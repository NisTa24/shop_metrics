puts "Seeding database..."

# Categories
categories = [
  { name: "Electronics", description: "Phones, laptops, gadgets and accessories" },
  { name: "Clothing", description: "Apparel for men, women and children" },
  { name: "Home & Kitchen", description: "Furniture, appliances and kitchenware" },
  { name: "Books", description: "Fiction, non-fiction, textbooks and more" },
  { name: "Sports & Outdoors", description: "Equipment and gear for sports and outdoor activities" },
  { name: "Health & Beauty", description: "Skincare, supplements and wellness products" },
  { name: "Toys & Games", description: "Board games, puzzles and children's toys" },
  { name: "Automotive", description: "Car parts, accessories and tools" },
  { name: "Garden", description: "Plants, tools and outdoor decor" },
  { name: "Office Supplies", description: "Stationery, organization and office equipment" }
].map { |attrs| Category.create!(attrs) }

puts "Created #{categories.size} categories"

# Tags
tag_names = %w[bestseller new-arrival sale premium eco-friendly limited-edition budget popular trending seasonal]
tags = tag_names.map { |name| Tag.create!(name: name) }
puts "Created #{tags.size} tags"

# Products
product_names = {
  "Electronics" => ["Wireless Headphones", "Bluetooth Speaker", "USB-C Hub", "Mechanical Keyboard", "Gaming Mouse",
                     "Webcam HD", "Portable Charger", "Smart Watch", "Tablet Stand", "LED Desk Lamp",
                     "Noise Cancelling Earbuds", "4K Monitor", "Laptop Sleeve", "Phone Case", "Screen Protector",
                     "HDMI Cable", "Wireless Mouse", "USB Flash Drive", "Power Strip", "Cable Organizer"],
  "Clothing" => ["Cotton T-Shirt", "Denim Jeans", "Running Shoes", "Winter Jacket", "Wool Sweater",
                  "Silk Scarf", "Leather Belt", "Canvas Sneakers", "Linen Shirt", "Yoga Pants",
                  "Rain Coat", "Polo Shirt", "Cargo Shorts", "Dress Socks", "Baseball Cap",
                  "Flannel Pajamas", "Hiking Boots", "Swim Trunks", "Cardigan", "Track Suit"],
  "Home & Kitchen" => ["Stainless Steel Pan", "Cutting Board Set", "Coffee Maker", "Blender", "Toaster",
                        "Kitchen Scale", "Knife Set", "Mixing Bowl Set", "Dish Rack", "Spice Rack",
                        "Throw Pillow", "Bath Towel Set", "Shower Curtain", "Candle Set", "Picture Frame",
                        "Storage Bins", "Door Mat", "Wall Clock", "Bookshelf", "Table Lamp"],
  "Books" => ["Ruby on Rails Guide", "JavaScript Patterns", "Data Structures 101", "Machine Learning Basics", "Clean Code",
              "The Great Novel", "History of Science", "Cooking Masterclass", "Photography Tips", "Travel Guide",
              "Python Cookbook", "System Design", "Algorithms", "Database Internals", "Web Security",
              "Startup Handbook", "Marketing 101", "Financial Planning", "Leadership Skills", "Mindfulness Guide"],
  "Sports & Outdoors" => ["Yoga Mat", "Resistance Bands", "Water Bottle", "Camping Tent", "Hiking Backpack",
                           "Jump Rope", "Dumbbell Set", "Cycling Gloves", "Running Armband", "Foam Roller",
                           "Tennis Racket", "Basketball", "Soccer Ball", "Golf Tees", "Fishing Rod",
                           "Climbing Harness", "Ski Goggles", "Surfboard Wax", "Kayak Paddle", "Archery Set"],
  "Health & Beauty" => ["Vitamin C Serum", "Moisturizer", "Sunscreen SPF50", "Face Wash", "Hair Oil",
                         "Protein Powder", "Multivitamins", "Essential Oils Set", "Face Mask Pack", "Lip Balm",
                         "Shampoo", "Conditioner", "Body Lotion", "Hand Cream", "Eye Cream",
                         "Dental Floss", "Electric Toothbrush", "Nail Kit", "Perfume", "Deodorant"],
  "Toys & Games" => ["Board Game Classic", "Puzzle 1000pc", "Building Blocks", "Card Game", "Remote Control Car",
                      "Action Figure", "Dollhouse", "Chess Set", "Yo-Yo", "Kite",
                      "Magic Kit", "Science Kit", "Art Set", "Nerf Blaster", "Stuffed Animal",
                      "Play-Doh Set", "Marble Run", "Train Set", "Drone Mini", "Robot Kit"],
  "Automotive" => ["Car Phone Mount", "Dash Cam", "Seat Covers", "Floor Mats", "Air Freshener",
                    "Jump Starter", "Tire Inflator", "Car Wax", "Microfiber Cloths", "Ice Scraper",
                    "Trunk Organizer", "Sun Shade", "License Plate Frame", "Key Finder", "Car Charger",
                    "Blind Spot Mirror", "Steering Wheel Cover", "Cargo Net", "Roof Rack", "Tow Strap"],
  "Garden" => ["Garden Hose", "Pruning Shears", "Flower Pots", "Compost Bin", "Bird Feeder",
                "Solar Lights", "Wheelbarrow", "Rake", "Watering Can", "Seed Starter Kit",
                "Lawn Mower Blade", "Garden Gloves", "Trellis", "Potting Soil", "Plant Food",
                "Outdoor Thermometer", "Patio Umbrella", "Hammock", "Fire Pit", "Grill Set"],
  "Office Supplies" => ["Ballpoint Pens", "Notebook Set", "Desk Organizer", "Stapler", "Paper Clips",
                         "Sticky Notes", "Whiteboard", "Markers Set", "File Folders", "Binder Clips",
                         "Desk Pad", "Letter Tray", "Pencil Sharpener", "Ruler", "Scissors",
                         "Tape Dispenser", "Envelopes", "Label Maker", "Calculator", "Stamp Pad"]
}

products = []
categories.each do |category|
  names = product_names[category.name] || []
  names.each do |name|
    product = Product.create!(
      name: name,
      category: category,
      price: (rand * 200 + 5).round(2),
      stock_quantity: rand(0..100)
    )
    # Assign 1-3 random tags
    product_tags = tags.sample(rand(1..3))
    product_tags.each { |tag| ProductTag.create!(product: product, tag: tag) }
    products << product
  end
end

puts "Created #{products.size} products"

# Customers
cities = [
  { city: "New York", state: "NY", country: "USA" },
  { city: "Los Angeles", state: "CA", country: "USA" },
  { city: "Chicago", state: "IL", country: "USA" },
  { city: "Houston", state: "TX", country: "USA" },
  { city: "Phoenix", state: "AZ", country: "USA" },
  { city: "London", state: nil, country: "UK" },
  { city: "Manchester", state: nil, country: "UK" },
  { city: "Toronto", state: "ON", country: "Canada" },
  { city: "Vancouver", state: "BC", country: "Canada" },
  { city: "Sydney", state: "NSW", country: "Australia" },
  { city: "Melbourne", state: "VIC", country: "Australia" },
  { city: "Berlin", state: nil, country: "Germany" },
  { city: "Paris", state: nil, country: "France" },
  { city: "Tokyo", state: nil, country: "Japan" },
  { city: "Mumbai", state: "MH", country: "India" }
]

first_names = %w[Alice Bob Charlie Diana Edward Fiona George Hannah Ivan Julia Kevin Laura Michael Nancy Oscar Patricia Quinn Rachel Steve Tina Uma Victor Wendy Xavier Yolanda Zach]
last_names = %w[Smith Johnson Williams Brown Jones Garcia Miller Davis Rodriguez Martinez Hernandez Lopez Gonzalez Wilson Anderson Thomas Taylor Moore Jackson Martin]

customers = []
200.times do |i|
  first = first_names.sample
  last = last_names.sample
  location = cities.sample
  customers << Customer.create!(
    name: "#{first} #{last}",
    email: "#{first.downcase}.#{last.downcase}#{i}@example.com",
    city: location[:city],
    state: location[:state],
    country: location[:country],
    joined_at: rand(730).days.ago
  )
end

puts "Created #{customers.size} customers"

# Orders
statuses = %w[pending processing shipped delivered delivered delivered delivered cancelled]
orders = []
1000.times do
  customer = customers.sample
  order = Order.create!(
    customer: customer,
    status: statuses.sample,
    ordered_at: rand(365).days.ago
  )

  # Each order has 1-5 items
  rand(1..5).times do
    product = products.sample
    OrderItem.create!(
      order: order,
      product: product,
      quantity: rand(1..4),
      unit_price: product.price
    )
  end

  orders << order
end

puts "Created #{orders.size} orders with #{OrderItem.count} order items"

# Reviews
reviews_count = 0
products.sample(150).each do |product|
  rand(1..8).times do
    Review.create!(
      product: product,
      customer: customers.sample,
      rating: rand(1..5),
      comment: [
        "Great product, highly recommend!",
        "Good value for the price.",
        "Decent quality, nothing special.",
        "Not what I expected, but okay.",
        "Poor quality, would not buy again.",
        "Absolutely love it! Best purchase ever.",
        "Works as described. Fast shipping.",
        "Average product. Does the job.",
        "Broke after a week. Very disappointed.",
        "Perfect gift idea. Everyone loved it.",
        "The quality exceeded my expectations.",
        "Would buy again. Five stars.",
        "Meh. It's fine I guess.",
        "Terrible experience. Avoid this product.",
        "Solid build quality. Worth every penny."
      ].sample
    )
    reviews_count += 1
  end
end

puts "Created #{reviews_count} reviews"
puts "Done seeding!"
