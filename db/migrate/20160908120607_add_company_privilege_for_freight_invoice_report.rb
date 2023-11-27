class AddCompanyPrivilegeForFreightInvoiceReport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "freight_invoice_report", description: "Can execute Freight Invoice Report", privilege_classification: "Reports")
  end

  def down
  	CompanyPrivilege.find_by_name('freight_invoice_report').try(:destroy)
  end
end
