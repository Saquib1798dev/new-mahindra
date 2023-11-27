class AddNewReferenceToRequestType < ActiveRecord::Migration
  def up
  	cct =CategoryCodeType.where(category: "RequestType", managed_by_shipx_customer: true, reference_1_desc: "SystemRequestType").last
  	cct.update_attributes!(reference_2_desc: "LoadTendering") if cct.present?
  end

  def down
  	cct =CategoryCodeType.where(category: "RequestType", managed_by_shipx_customer: true, reference_1_desc: "SystemRequestType", reference_2_desc: "LoadTendering").last
  	cct.update_attributes!(reference_2_desc: nil) if cct.present?
  end
end
