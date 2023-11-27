class AddPriviligeViewCharge < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create!(:name => 'view_charges_for_prepaid_or_to_pay', :description => 'Can view Charges For Prepaid or To Pay', privilege_classification: 'Freight Billing')
  end

  def down
  	CompanyPrivilege.find_by_name('view_charges_for_prepaid_or_to_pay').try(:destroy)
  end
end
