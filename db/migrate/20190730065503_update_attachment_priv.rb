class UpdateAttachmentPriv < ActiveRecord::Migration
  def up
  	cp=CompanyPrivilege.where(name: "can_manage_attachment", description: "Can manage attachment", privilege_classification: "Others").last  
    cp.update_attributes( :privilege_classification => nil) if cp.present?
  end

  def down
  end
end
