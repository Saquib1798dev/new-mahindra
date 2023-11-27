class AddRfpColumnsToRequests < ActiveRecord::Migration
  def self.up
    add_column :requests, :origin_region_radius,       :integer
    add_column :requests, :destination_region_radius,  :integer
    add_column :requests, :rfp_start_date,             :datetime
    add_column :requests, :rfp_end_date,               :datetime
    add_column :requests, :rfp_due_date,               :datetime
  end

  def self.down
    remove_column :requests, :origin_region_radius
    remove_column :requests, :destination_region_radius
    remove_column :requests, :rfp_start_date
    remove_column :requests, :rfp_end_date
    remove_column :requests, :rfp_due_date
  end
end
