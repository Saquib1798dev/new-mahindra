class RenameShipperIdInRequestsToRequesterId < ActiveRecord::Migration
  def self.up
    rename_column :requests, :shipper_id, :requester_id
  end

  def self.down
    rename_column :requests, :requester_id, :shipper_id
  end
end
