class AddActiveToProducts < ActiveRecord::Migration
  def self.up
    begin; remove_index :products, :name => :index_products_on_shipper_id_and_name ; rescue; end;
    add_index :products, [:shipper_id, :name], :name => :index_products_on_shipper_id_and_name, :unique => true
    add_column :products, :active, :boolean, :null => false, :default => true
  end

  def self.down
    begin; remove_index :products, :name => :index_products_on_shipper_id_and_name ; rescue; end;
    remove_column :products, :active
  end
end
