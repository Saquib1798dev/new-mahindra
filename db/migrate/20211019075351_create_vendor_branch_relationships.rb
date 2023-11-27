class CreateVendorBranchRelationships < ActiveRecord::Migration
  def change
    create_table :vendor_branch_relationships do |t|
      t.integer :vendor_id
      t.integer :facility_id

      t.timestamps
    end
  end
end
