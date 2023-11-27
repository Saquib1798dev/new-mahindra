class AddPrivilegeClassificationsToUnclassifiedPrivileges < ActiveRecord::Migration
  def up
  	#Company Privilege
    CompanyPrivilege.where(description: ["Can create consignment from request"]).update_all(privilege_classification: 'Pick up Request')
    CompanyPrivilege.where(description: ["Consignment Entry form", "Can book turbo outsourced consignment", "Can cancel consignment", "Can book turbo manual outsourced consignment", "Can edit consignment after dispatch"]).update_all(privilege_classification: 'Consignments')
    CompanyPrivilege.where(description: ["Can view manifest planner"]).update_all(privilege_classification: 'Manifests')
    CompanyPrivilege.where(description: ["Can View Inventory"]).update_all(privilege_classification: 'Inventory')
    CompanyPrivilege.where(description: ["Can view procurement charges", "Can edit procurement charges"]).update_all(privilege_classification: 'Freight Billing')
    CompanyPrivilege.where(description: ["Can Record Pick Up on handheld", "Can Record Delivery on handheld", "Can Scan Delivery on handheld", "Can Record Secondary on handheld", "Can Load Trailer on handheld", "Can Unload Trailer on handheld"]).update_all(privilege_classification: 'Mobile - Browser')
    CompanyPrivilege.where(description: ["Can execute on time delivery report", "Can execute on service provider delivery performance report", "Can execute on customer delivery performance report", "Can execute consignment status report"]).update_all(privilege_classification: 'Reports')
  end

  def down
  end
end
