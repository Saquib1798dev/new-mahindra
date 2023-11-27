class AddPrivilegeForServiceOrderImport < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(description: 'Can Upload Service Order', name: 'import_service_orders', privilege_classification: 'File Uploads') unless CompanyPrivilege.where(name: "import_service_orders").exists?
  end

  def down
    CompanyPrivilege.where(name: "import_service_orders", description: "Can Upload Service Order", privilege_classification: "File Uploads").map(&:destroy)
  end
end
