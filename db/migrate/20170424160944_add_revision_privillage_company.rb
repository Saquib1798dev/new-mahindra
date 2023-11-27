class AddRevisionPrivillageCompany < ActiveRecord::Migration
  def self.up
  	["Revision Consignment","Revision Consignment Charge"].each do |privileage|
  		CompanyPrivilege.create(name:privileage.gsub(" ","_").downcase,description:privileage,privilege_classification:"Revision")
  	end
  end

  def self.down
    CompanyPrivilege.delete_all(privilege_classification:"Revision")
  end
end
