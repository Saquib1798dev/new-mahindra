class AddPriviligeManageBulkInvoice < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create!(:name => 'manage_bulk_invoices', :description => 'Can Manage Bulk Invoices', privilege_classification: 'Freight Billing')
  end

  def down
  	CompanyPrivilege.find_by_name('manage_bulk_invoices').try(:destroy)
  end
end
