class AddNewColumnsToProducts < ActiveRecord::Migration
  def self.up
    add_column :products, :uom,       :string, :limt => 20
    add_column :products, :length,    :string, :limt => 10
    add_column :products, :width,     :string, :limt => 10
    add_column :products, :height,    :string, :limt => 10
    add_column :products, :unit_type, :string, :limt => 20
  end

  def self.down
    remove_column :products, :uom
    remove_column :products, :length
    remove_column :products, :width
    remove_column :products, :height
    remove_column :products, :unit_type
  end
end
