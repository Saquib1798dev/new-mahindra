class MakeRfpStartAndDueDateToDate < ActiveRecord::Migration
  def self.up
    change_column :requests, :rfp_start_date, :date
    change_column :requests, :rfp_end_date, :date
    change_column :requests, :rfp_due_date, :date
  end

  def self.down
    change_column :requests, :rfp_start_date, :datetime
    change_column :requests, :rfp_end_date, :datetime
    change_column :requests, :rfp_due_date, :datetime
  end
end
