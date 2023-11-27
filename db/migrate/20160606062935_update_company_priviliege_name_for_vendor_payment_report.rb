class UpdateCompanyPriviliegeNameForVendorPaymentReport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.where(name: "vendor_payment_report").update_all(name: 'secondary_lr_or_challan_report', description: 'can execute Secondary LR/Challan Report')
  end

  def down
  	CompanyPrivilege.find_by_name('secondary_lr_or_challan_report').try(:destroy)
  end
end
