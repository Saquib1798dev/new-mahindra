class CanEmailChallan < ActiveRecord::Migration
  def up
    CompanyPrivilege.create!(:name => 'email_challan', :description => 'Can Email Challan', privilege_classification: 'Challans')
  end

  def down
    CompanyPrivilege.find_by_name('email_challan').try(:destroy)
  end
end
