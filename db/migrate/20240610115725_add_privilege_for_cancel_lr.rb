class AddPrivilegeForCancelLr < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(description: 'Can Upload Cancel Consignment', name: 'upload_cancel_consignment', privilege_classification: 'File Uploads') unless CompanyPrivilege.where(name: "upload_cancel_consignment", privilege_classification: "File Uploads").exists?
  end

  def down
    CompanyPrivilege.where(name: "upload_cancel_consignment", description: "Can Upload Cancel Consignment", privilege_classification: "File Uploads").map(&:destroy)
  end
end
