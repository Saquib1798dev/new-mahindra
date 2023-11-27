class AddLrCreateAndDispatchPrToMobile < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "can_create_lr_and_dispatch_trip", description: "Can Create Lr and Dispatch Trip", privilege_classification: "Mobile - Browser")
  end

  def down
  	CompanyPrivilege.find_by_name("can_create_lr_and_dispatch_trip").try(:destroy)
  end
end
