class CanEmailChallanOthers < ActiveRecord::Migration
  def up
  	cp = CompanyPrivilege.where(:name => 'email_challan', :description => 'Can Email Challan')
    cp.update_all(privilege_classification: nil) if cp.present?
  end
end
