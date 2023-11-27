class AddFlagsToCompany < ActiveRecord::Migration
  def up
	add_column :companies, :consignor_address_type, :string
	add_column :companies, :consignee_address_type, :string
  end

  def down
	remove_column :companies, :consignor_address_type
	remove_column :companies, :consignee_address_type
  end
end
