class AddCompanyPrivilegeForEditLr < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create!(name: "edit_consignment_after_dispatch", description: "Can edit consignment after dispatch") unless CompanyPrivilege.find_by_name("edit_consignment_after_dispatch").present?
  end

  def down
  	CompanyPrivilege.where(name: "edit_consignment_after_dispatch").map(&:destroy)
  end
end
