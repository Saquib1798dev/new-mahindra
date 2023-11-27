class AddCompanyNameInvoice < ActiveRecord::Migration
  def up
    add_column :invoices, :company_name, :string unless column_exists?(:invoices, :company_name)
  end

  def down
    remove_column :invoices, :company_name if column_exists?(:invoices, :company_name)
  end
end
