class AddPrivilegeToSignInvoicePdf < ActiveRecord::Migration
  def up
    CompanyPrivilege.create!(:name => 'sign_invoice', :description => 'Can Sign Invoice', privilege_classification: 'Freight Billing') unless CompanyPrivilege.where(name: 'sign_invoice', description: 'Can Sign Invoice').present?
   end

  def down
    cp = CompanyPrivilege.find_by_name('sign_invoice')
    cp.map(&:destroy) if cp.present?
  end
end
