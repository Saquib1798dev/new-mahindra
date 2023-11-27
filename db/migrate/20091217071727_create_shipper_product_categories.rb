class CreateShipperProductCategories < ActiveRecord::Migration
  def self.up
    create_table :product_categories do |t|
      t.column :shipper_id, :integer
      t.column :name, :string
    end
  end

  def self.down
    drop_table :product_categories
  end
end
