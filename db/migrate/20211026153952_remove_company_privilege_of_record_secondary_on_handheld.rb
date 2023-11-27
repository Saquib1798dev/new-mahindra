class RemoveCompanyPrivilegeOfRecordSecondaryOnHandheld < ActiveRecord::Migration
  def change
  	CompanyPrivilege.where(description: ["Plan across facilities", "Can Manage Docks"]).update_all(privilege_classification: "Manifests")
  	CompanyPrivilege.where(description: ["Can manage lane", "Can Manage Warehouse"]).update_all(privilege_classification: "Settings")
  	CompanyPrivilege.where(description: "Can manage attachment").update_all(privilege_classification: nil)

  	CompanyPrivilege.where(description: ["Can Record Secondary on handheld", "Load Trailer (M)", "Unload Trailer (M)"]).map(&:destroy)
  	CompanyPrivilege.where(description: "Record Tracking# (M)").map(&:destroy)
  end

end
