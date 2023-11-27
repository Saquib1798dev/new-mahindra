class UpdateAttachmentPrivilege < ActiveRecord::Migration
  def up
    cp=CompanyPrivilege.where(name: "can_delete_attachment", description: "Can delete attachment", privilege_classification: "Attachments").last  
    cp.update_attributes( :name => "can_manage_attachment" , :description => "Can manage attachment" ) if cp.present?
  end

  def down

  end
end
