class AddMasterPackageLabelToPackageItem < ActiveRecord::Migration
  def change
    add_column :package_items, :master_package_label, :string
    add_index :package_items, :master_package_label
  end
end
