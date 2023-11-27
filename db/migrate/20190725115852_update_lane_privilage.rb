class UpdateLanePrivilage < ActiveRecord::Migration
  def up
  	 cp=CompanyPrivilege.where(name: "can_create_lane", description: "Can create lane", privilege_classification: "Lanes").last  
    cp.update_attributes( :name => "can_manage_lane" , :description => "Can manage lane" ) if cp.present?
  end

  def down
  end
end
