class AddCompanyPrivillegeForProcurmentCharges < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create!(name: "view_procurement_charges", description: "Can view procurement charges") unless CompanyPrivilege.find_by_name("view_procurement_charges").present?
  	CompanyPrivilege.create!(name: "edit_procurement_charges", description: "Can edit procurement charges") unless CompanyPrivilege.find_by_name("edit_procurement_charges").present?
  end

  def down
  	CompanyPrivilege.where(name: "view_procurement_charges").map(&:destroy)
  	CompanyPrivilege.where(name: "edit_procurement_charges").map(&:destroy)
  end
end
