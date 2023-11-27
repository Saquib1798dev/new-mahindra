class AddPrivilegeToCancelInvoice < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create!(:name => 'can_cancel_or_revise_invoice', :description => 'Can Cancel Or Revise Invoice', privilege_classification: 'Freight Billing')
  end

  def down
  	CompanyPrivilege.find_by_name('can_cancel_or_revise_invoice').try(:destroy)
  end
end
