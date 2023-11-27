class AddGenericCustomerToCompany < ActiveRecord::Migration
  def self.up
  	unless column_exists?(:companies, :is_generic_customer)
    add_column :companies, :is_generic_customer, :boolean
    end
  end

  def self.down
  	if column_exists?(:companies, :is_generic_customer)
    remove_column :companies, :is_generic_customer
    end
  end
end
