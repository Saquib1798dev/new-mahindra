class AddProvisionChargeColumn < ActiveRecord::Migration
  def up
    add_column :provision_headers, :provision_date, :datetime
    add_column :provision_details, :revenue_charges, :text
    add_column :provision_details, :cost_charges, :text
  end

  def down
    remove_column :provision_headers, :provision_date
    remove_column :provision_details, :revenue_charges
    remove_column :provision_details, :cost_charges
  end
end
