class AddCurrentEtaInTransportOrders < ActiveRecord::Migration
  def self.up
    rename_column :transport_orders, :eta, :original_eta
    add_column    :transport_orders, :current_eta, :datetime
    Lr.all.each { |lr| lr.save(false) }
  end

  def self.down
    remove_column :transport_orders, :current_eta
    rename_column :transport_orders, :original_eta, :eta
  end
end
