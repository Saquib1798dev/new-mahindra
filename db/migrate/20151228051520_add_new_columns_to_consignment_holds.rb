class AddNewColumnsToConsignmentHolds < ActiveRecord::Migration
  def self.up
    add_column :consignment_holds, :remarks,       :string
  end

  def self.down
    remove_column :consignment_holds, :remarks
  end
end
