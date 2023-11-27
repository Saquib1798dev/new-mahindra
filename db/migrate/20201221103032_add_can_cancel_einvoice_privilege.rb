class AddCanCancelEinvoicePrivilege < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.where(description: 'Can Cancel E-Invoice' , name: 'can_cancel_einvoice', privilege_classification: 'Freight Billing')
    CompanyPrivilege.create(description: 'Can Cancel E-Invoice' , name: 'can_cancel_einvoice', privilege_classification: 'Freight Billing') unless cp.present?
  end

  def down
    cp = CompanyPrivilege.where(name: 'can_cancel_einvoice', privilege_classification: 'Freight Billing')
    cp.map(&:destroy) if cp.present?
  end
end
