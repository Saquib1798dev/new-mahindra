class SendEmailPrivilege < ActiveRecord::Migration
  def up
    CompanyPrivilege.create!(:name => 'email_invoice', :description => 'Can Email Invoice', privilege_classification: 'Freight Billing')
    CompanyPrivilege.create!(:name => 'email_lr', :description => 'Can Email Lr', privilege_classification: 'Consignments')
  end

  def down
    CompanyPrivilege.find_by_name('email_invoice').try(:destroy)
    CompanyPrivilege.find_by_name('email_lr').try(:destroy)
  end
end
