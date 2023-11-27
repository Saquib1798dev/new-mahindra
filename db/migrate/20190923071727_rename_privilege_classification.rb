class RenamePrivilegeClassification < ActiveRecord::Migration
  def change
  	cp=CompanyPrivilege.where(name: "manage_transportation_services", description: "Manage Transportation Services", privilege_classification: "settings").last
    cp.update_attributes(:privilege_classification => "Settings", :description => "Can Manage Transportation Services") if cp.present?
  end
end
