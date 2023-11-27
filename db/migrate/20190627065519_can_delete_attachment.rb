class CanDeleteAttachment < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "can_delete_attachment", description: "Can delete attachment", privilege_classification: "Attachments")
  end

  def down
  	CompanyPrivilege.where(name: "can_delete_attachment", description: "Can delete attachment", privilege_classification: "Attachments").map(&:destroy)
  end
end
