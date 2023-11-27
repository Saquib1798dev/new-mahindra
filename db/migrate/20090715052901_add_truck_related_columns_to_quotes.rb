class AddTruckRelatedColumnsToQuotes < ActiveRecord::Migration
  def self.up
    add_column :quotes, :is_ftl, :boolean, :default => false
    add_column :quotes, :truck_type, :string, :limit => 20
    add_column :quotes, :truck_category, :string, :limit => 25
    add_column :quotes, :number_of_trucks_required, :integer
    add_column :quotes, :is_gps_tracking_required, :boolean, :default => false
    add_column :quotes, :is_at_shipper_risk, :boolean, :default => true
    add_column :quotes, :is_consignment_insured, :boolean, :default => false
    add_column :quotes, :pickup_ready_at, :datetime
  end

  def self.down
    remove_column :quotes, :is_ftl
    remove_column :quotes, :truck_type
    remove_column :quotes, :truck_category
    remove_column :quotes, :number_of_trucks_required
    remove_column :quotes, :is_gps_tracking_required
    remove_column :quotes, :is_at_shipper_risk
    remove_column :quotes, :is_consignment_insured
    remove_column :quotes, :pickup_ready_at
  end
end
