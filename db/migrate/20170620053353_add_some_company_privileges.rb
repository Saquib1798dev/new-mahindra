class AddSomeCompanyPrivileges < ActiveRecord::Migration
  def up
  	["manage_products"].each do |value|
  		description = "Can " + value.gsub("_", " ").downcase
  		CompanyPrivilege.find_or_create_by_name_and_description_and_privilege_classification(value, description, "Settings")
  	end
  end

  def down
  	CompanyPrivilege.find_by_name("manage_products").try(:destroy)
  end
end
