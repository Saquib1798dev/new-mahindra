class AddCompanyPrivilegeToCaptureFuelRates < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create!(name: 'can_capture_fuel_rates', description: 'Can capture fuel rates') unless CompanyPrivilege.where(name: 'can_capture_fuel_rates').present?
  end

  def down
  end
end
