class AddOriginalShipperGroupIdToContracts < ActiveRecord::Migration
  def change
    add_column :contracts, :original_shipper_group_id, :integer unless column_exists?(:contracts, :original_shipper_group_id)
  end
end
