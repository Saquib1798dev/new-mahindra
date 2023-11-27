class AddColumnConsolidatedEwayBillStatusToSubManifest < ActiveRecord::Migration
  def up
    add_column :sub_manifests, :consolidated_eway_bill_status, :string unless column_exists?(:sub_manifests, :consolidated_eway_bill_status)
  end

  def down
    remove_column :sub_manifests, :consolidated_eway_bill_status if column_exists?(:sub_manifests, :consolidated_eway_bill_status)
  end
end
