class AddNewColumnAllowEwbOwnershipTransferToCompanyTable < ActiveRecord::Migration
  def up
    add_column :companies, :allow_ewb_ownership_transfer, :boolean unless column_exists?(:companies, :allow_ewb_ownership_transfer)
  end

  def down
    remove_column :companies, :allow_ewb_ownership_transfer if column_exists?(:companies, :allow_ewb_ownership_transfer)
  end
end
