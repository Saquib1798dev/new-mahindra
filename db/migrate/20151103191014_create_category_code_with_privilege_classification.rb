class CreateCategoryCodeWithPrivilegeClassification < ActiveRecord::Migration
  def up
    #Category Codes
    [["RFP", "PrivilegeClassification"],
      ["Pick up Request", "PrivilegeClassification"],
      ["Consignments", "PrivilegeClassification"],
      ["Manifests", "PrivilegeClassification"],
      ["Inventory", "PrivilegeClassification"],
      ["Vehicles", "PrivilegeClassification"],
      ["Freight Billing", "PrivilegeClassification"],
      ["Mobile - Browser", "PrivilegeClassification"],
      ["Reports", "PrivilegeClassification"]].each { |name, category|
      if CategoryCode.where(name: name, category: category).count.zero?
        CategoryCode.create(name: name, category: category)
        puts "Inserted CategoryCode: #{name} / #{category}"
      end
    }

    #Company Privilege
    CompanyPrivilege.where(description: ["Manage RFP", "Can view initiated RFPs", "Can view received RFPs"]).update_all(privilege_classification: 'RFP')
    CompanyPrivilege.where(description: ["Can reassign transporter", "Can view initiated Quotes", "Can view received Quotes", "Can view Pickup Requests", "Can Cancel Requests", "Can create multiple requests", "Procure against request", "Can create pickup request"]).update_all(privilege_classification: 'Pick up Request')
    CompanyPrivilege.where(description: ["Create Consignment", "Can Record Delivery", "Can View Consignment Tab", "Procure against consignment", "Create consignment from challan", "Can procure against delivered consignments", "Can record event for consignment", "Can record pick for consignment", "Record Internal Consignment", "Record Consignment", "Can add or remove hold", "Print Package Labels"]).update_all(privilege_classification: 'Consignments')
    CompanyPrivilege.where(description: ["Manage Manifests", "Procure against manifest"]).update_all(privilege_classification: 'Manifests')
    CompanyPrivilege.where(description: ["Can adjust inventory"]).update_all(privilege_classification: 'Inventory')
    CompanyPrivilege.where(description: ["Manage Vehicle Availabilities", "Manage Attached Vehicles", "Manage Vehicles"]).update_all(privilege_classification: 'Vehicles')
    CompanyPrivilege.where(description: ["Can edit charges", "Can view charges", "Can view Customer Invoices", "Can view Vendor Invoices", "Can view Mediated Invoices"]).update_all(privilege_classification: 'Freight Billing')
    CompanyPrivilege.where(description: ["Unload Trailer by Package Scan (M)", "Load Trailer by Package Scan (M)" ]).update_all(privilege_classification: 'Mobile - Browser')
    CompanyPrivilege.where(description: ["Can execute shipment and delivery detail report", "Can execute delivery summary report", "Can execute shipment summary report", "Can execute vendor payment report", "Can execute procurement efficiency report'", "Can execute request status report", "Can execute monthly target report", "Can execute inventory report", "Can execute inventory audit report", "Can execute empty locations report"]).update_all(privilege_classification: 'Reports')
  end

  def down
  end
end
