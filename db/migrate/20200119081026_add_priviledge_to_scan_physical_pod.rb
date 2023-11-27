class AddPriviledgeToScanPhysicalPod < ActiveRecord::Migration
   def up
  	CompanyPrivilege.create(name: "can_scan_physical_pod",description: "Can Scan Physical POD", privilege_classification: "PODs") 
  end

  def down
  	CompanyPrivilege.find_all_by_name('can_scan_physical_pod').last.try(:destroy)
  end
end
