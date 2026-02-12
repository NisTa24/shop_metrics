class CreateProductTags < ActiveRecord::Migration[8.1]
  def change
    create_table :product_tags do |t|
      t.bigint :product_id, null: false
      t.bigint :tag_id, null: false

      t.timestamps
    end

    add_foreign_key :product_tags, :products
    add_foreign_key :product_tags, :tags
  end
end
