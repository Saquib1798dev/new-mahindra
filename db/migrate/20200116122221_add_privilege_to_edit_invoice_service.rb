class AddPrivilegeToEditInvoiceService < ActiveRecord::Migration
   def up
  	CompanyPrivilege.create(name: "can_override_invoice_service",description: "Can Override Invoice Service", privilege_classification: "Freight Billing") 
  end

  def down
  	CompanyPrivilege.find_all_by_name('can_override_invoice_service').last.try(:destroy)
  end
end
