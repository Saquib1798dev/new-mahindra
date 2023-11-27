class AddColumnsPodBillAccountingFacilityToContract < ActiveRecord::Migration
 def up
    add_column :contracts, :pod_destination_facility_id, :integer unless column_exists?(:contracts,:pod_destination_facility_id)
    add_column :contracts, :bill_processing_facility_id, :integer unless column_exists?(:contracts,:bill_processing_facility_id)
    add_column :contracts, :accounting_facility_id, :integer unless column_exists?(:contracts,:accounting_facility_id)
  end

  def down
    remove_column :contracts, :pod_destination_facility_id if column_exists?(:contracts,:pod_destination_facility_id)
    remove_column :contracts, :bill_processing_facility_id if column_exists?(:contracts,:bill_processing_facility_id)
    remove_column :contracts, :accounting_facility_id if column_exists?(:contracts,:accounting_facility_id)
  end
end
