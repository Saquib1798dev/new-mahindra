class AddColumnInDriversTable < ActiveRecord::Migration
  def up
  	 add_column :drivers, :pan_number, :string
  	 add_column :drivers, :aadhar_number, :string
  	 add_column :drivers, :bank_name, :string
  	 add_column :drivers, :account_number, :string
  	 add_column :drivers, :bank_branch, :string
  	 add_column :drivers, :licence_expiring_at, :date
  end

  def down
  	 remove_column :drivers, :pan_number
  	 remove_column :drivers, :aadhar_number
  	 remove_column :drivers, :bank_name
  	 remove_column :drivers, :account_number
  	 remove_column :drivers, :bank_branch
  	 remove_column :drivers, :licence_expiring_at
  end
end
