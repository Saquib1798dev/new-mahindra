class DeleteCancelOrRevisePrivilege < ActiveRecord::Migration
  def up
  	CompanyPrivilege.delete_all(:name => 'can_cancel_or_revise_invoice', :description => 'Can Cancel Or Revise Invoice', privilege_classification: 'Freight Billing')
  end

  def down
  end
end
