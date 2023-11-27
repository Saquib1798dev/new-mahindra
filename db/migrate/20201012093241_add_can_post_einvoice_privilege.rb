class AddCanPostEinvoicePrivilege < ActiveRecord::Migration
  def up
  	cp = CompanyPrivilege.where(description: 'Can Post E-Invoice' , name: 'can_post_einvoice', privilege_classification: 'Freight Billing')
  	CompanyPrivilege.create(description: 'Can Post E-Invoice' , name: 'can_post_einvoice', privilege_classification: 'Freight Billing') unless cp.present?
  end

  def down
  	cp = CompanyPrivilege.where(name: 'can_post_einvoice', privilege_classification: 'Freight Billing')
    cp.map(&:destroy) if cp.present?
  end
end
