class WeightUpdatedManually < ActiveRecord::Migration
  def self.up
    add_column  :transport_orders, :weight_updated_manually, :boolean
    add_column  :requests,         :weight_updated_manually, :boolean
  end

  def self.down
    remove_column  :requests,         :weight_updated_manually
    remove_column  :transport_orders, :weight_updated_manually
  end
end
