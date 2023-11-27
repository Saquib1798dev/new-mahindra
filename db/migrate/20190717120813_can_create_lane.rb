class CanCreateLane < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "can_create_lane", description: "Can create lane", privilege_classification: "Lanes")
  end

  def down
  	CompanyPrivilege.create(name: "can_create_lane", description: "Can create lane", privilege_classification: "Lanes").map(&:destroy)
  end
end
