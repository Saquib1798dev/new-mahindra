class PrivilegeForRecomputeCharges < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(description: 'Can Upload Bulk Recompute Customer Charges' , name: 'import_recompute_customer_charges', privilege_classification: 'File Uploads') unless CompanyPrivilege.where(name: "import_recompute_customer_charges").exists?
    CompanyPrivilege.create(description: 'Can Upload Bulk Recompute Vendor Charges' , name: 'import_recompute_vendor_charges', privilege_classification: 'File Uploads') unless CompanyPrivilege.where(name: "import_recompute_vendor_charges").exists?
  end

  def down
    CompanyPrivilege.where(name: "import_recompute_customer_charges", description: "Can Upload Bulk Recompute Customer Charges", privilege_classification: "File Uploads").map(&:destroy)
    CompanyPrivilege.where(name: "import_recompute_vendor_charges", description: "Can Upload Bulk Recompute Vendor Charges", privilege_classification: "File Uploads").map(&:destroy)

  end
end
