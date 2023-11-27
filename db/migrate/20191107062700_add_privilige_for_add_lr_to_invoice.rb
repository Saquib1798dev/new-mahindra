class AddPriviligeForAddLrToInvoice < ActiveRecord::Migration
   def up
    CompanyPrivilege.create(:name => "add_lrs_to_invoice", :description => "Can add Lrs/challans to Invoice", privilege_classification: "Freight Billing")
  end

  def down
    CompanyPrivilege.find_by_name("add_lrs_to_invoice").try(:destroy)
  end
end
