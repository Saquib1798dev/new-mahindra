class AddIsRfpToRequests < ActiveRecord::Migration
  def self.up
    add_column :requests, :is_rfp, :boolean, :default => false
  end

  def self.down
    remove_column :requests, :is_rfp
  end
end
