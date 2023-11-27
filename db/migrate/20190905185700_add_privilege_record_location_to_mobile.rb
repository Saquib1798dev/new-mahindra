class AddPrivilegeRecordLocationToMobile < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "consignment_record_location_for_mobile2", description: "Can Record Location for Lr", privilege_classification: "Mobile - Browser")
  end

  def down
  	CompanyPrivilege.find_by_name('consignment_record_location_for_mobile2').try(:destroy)
  end
end
