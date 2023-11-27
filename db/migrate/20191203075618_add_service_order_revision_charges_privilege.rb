class AddServiceOrderRevisionChargesPrivilege < ActiveRecord::Migration
  def self.up
  	["Can Revise Vendor Charges","Can Revise Customer Charges"].each do |privilege|
  		CompanyPrivilege.create(name:privilege.gsub(" ","_").downcase,description:privilege,privilege_classification:"Revision")
  	end
  end

  def self.down
    CompanyPrivilege.delete_all(privilege_classification:"Revision")
  end
end

