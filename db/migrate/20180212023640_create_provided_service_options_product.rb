class CreateProvidedServiceOptionsProduct < ActiveRecord::Migration
  def self.up
    create_table :service_products do |t|
      t.integer  :product_id
      t.string   :grouping_type
      t.integer  :grouping_id
      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :service_products
  end
end
