class AddColumnConsolidateEwayBillNumberToSubManifestTable < ActiveRecord::Migration
  def up
    add_column :sub_manifests, :consolidated_eway_bill_number, :string unless column_exists?(:sub_manifests, :consolidated_eway_bill_number)
  end

  def down
    remove_column :sub_manifests, :consolidated_eway_bill_number if column_exists?(:sub_manifests, :consolidated_eway_bill_number)
  end
end
