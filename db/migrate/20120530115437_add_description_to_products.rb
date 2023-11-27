class AddDescriptionToProducts < ActiveRecord::Migration
  def self.up
    add_column   :products, :description,   :string, :limit => 255
    add_column   :products, :display_name,  :string, :limit => 510
    Product.all.map { |p| p.display_name = p.name; p.save! }
  end

  def self.down
    remove_column   :products, :description
    remove_column   :products, :display_name
  end
end
