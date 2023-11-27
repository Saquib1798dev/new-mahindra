class ChangeStatusToInteger < ActiveRecord::Migration
  def self.up
    change_column :consignments, :status, :integer
    change_column :events, :event_type, :integer
  end

  def self.down
    change_column :consignments, :status, :string
    change_column :events, :event_type, :string
  end
end
