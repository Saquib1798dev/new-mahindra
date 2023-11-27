class AddCompanyPrivilegeForZeroFreightChargeReport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "zero_freight_charge_report", description: "Can execute Zero Freight Charge report", privilege_classification: "Reports")
  end

  def down
  	CompanyPrivilege.find_by_name('zero_freight_charge_report').try(:destroy)
  end
end
