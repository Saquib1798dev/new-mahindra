class AddConsignorConsigneePriviledge < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "can_create_consignor_consignee",
                            description: "Can Create Consignor Consignee",
                            privilege_classification: "Consignments")
    
  end

  def down
    CompanyPrivilege.where(name: "can_create_consignor_consignee",
                           description: "Can Create Consignor Consignee",
                           privilege_classification: "Consignments").map(&:destroy)
    
  end
end
