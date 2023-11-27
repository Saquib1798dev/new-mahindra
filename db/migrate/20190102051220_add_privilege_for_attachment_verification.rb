class AddPrivilegeForAttachmentVerification < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: 'can_verify_attachments', description: 'Can Verify Attachments', privilege_classification: "Freight Billing")
  end

  def down
    CompanyPrivilege.where(name: 'can_verify_attachments', description: 'Can Verify Attachments', privilege_classification: "Freight Billing").destroy_all
  end
end
