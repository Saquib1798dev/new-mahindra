class AddStiToLrs < ActiveRecord::Migration
  def self.up
    rename_table :lrs, :transport_orders
    add_column   :transport_orders, :type, :string, :limit => 20
    TransportOrder.update_all(:type => 'Lr')
  end

  def self.down
    remove_column :transport_orders, :type
    rename_table  :transport_orders, :lrs
  end
end
