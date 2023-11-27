class AddLrCloseCompanyPrivilege < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create!(name: "close_consignment", description: "Can close consignment", privilege_classification: 'Consignments') unless CompanyPrivilege.find_by_name("close_consignment").present?
  end

  def down
  	CompanyPrivilege.where(name: "close_consignment").map(&:destroy)
  end
end
