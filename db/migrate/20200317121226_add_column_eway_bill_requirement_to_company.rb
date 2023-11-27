class AddColumnEwayBillRequirementToCompany < ActiveRecord::Migration
  def up 
    add_column :companies, :eway_bill_process_requirement, :string unless column_exists?(:companies, :eway_bill_process_requirement)
  end

  def down
    remove_column :companies, :eway_bill_process_requirement if column_exists?(:companies, :eway_bill_process_requirement)
  end
end
