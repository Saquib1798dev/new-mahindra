class AddPrimaryCustomerPrivilege < ActiveRecord::Migration
  def up
  	["manage_primary_customers","manage_primary_customer_facilities","manage_users","manage_vendors","manage_company"].each do |value|
  		description = "Can " + value.gsub("_", " ").downcase
  		CompanyPrivilege.find_or_create_by_name_and_description_and_privilege_classification(value, description, "Settings")
  	end
  end

  def down
    CompanyPrivilege.find_by_name("manage_primary_customers").try(:destroy)
    CompanyPrivilege.find_by_name("manage_primary_customer_facilities").try(:destroy)
    CompanyPrivilege.find_by_name("manage_users").try(:destroy)
    CompanyPrivilege.find_by_name("manage_vendors").try(:destroy)
    CompanyPrivilege.find_by_name("manage_company").try(:destroy)
  end
end
