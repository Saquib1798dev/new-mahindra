class AddPrivilegeToGeneratePodsZip < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "can_generate_pods_zip",description: "Can generate PODs Zip", privilege_classification: "PODs") unless CompanyPrivilege.find_by_name("can_generate_pods_zip").present?
  	
  end

  def down
  	CompanyPrivilege.find_all_by_name(["can_generate_pods_zip"]).map(&:destroy)
  end
end
