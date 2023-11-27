class PrivilegeForRecordPaymentImport < ActiveRecord::Migration
  def up

    CompanyPrivilege.create(description: 'Can Upload Record Payment' , name: 'import_record_payments', privilege_classification: 'File Uploads') unless CompanyPrivilege.where(name: "can_upload_record_payment").exists?
  end

  def down
  	CompanyPrivilege.where(name: "import_record_payments", description: "Can Upload Record Payment", privilege_classification: "File Uploads").map(&:destroy)
  end
end
