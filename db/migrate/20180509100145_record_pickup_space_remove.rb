class RecordPickupSpaceRemove < ActiveRecord::Migration
  def change
  	CompanyPrivilege.where(name: "record_pickup_on_handheld ").update_all(name: "record_pickup_on_handheld") #space removed
  end
end
