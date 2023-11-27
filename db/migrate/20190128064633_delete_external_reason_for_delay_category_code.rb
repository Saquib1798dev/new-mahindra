class DeleteExternalReasonForDelayCategoryCode < ActiveRecord::Migration
  def up
  	CategoryCodeType.where(category: "ReasonForDelay").update_all(reference_1_desc: "External")
  	external_codes = CategoryCode.where(category: "ExternalReasonForDelay").map(&:name)
  	CategoryCode.where(category: "ReasonForDelay", name: external_codes).update_all(reference_1: 'Yes')
  	CategoryCode.where(category: "ReasonForDelay").where("reference_1 is null").update_all(reference_1: 'No')
  	CategoryCode.where(category: "ExternalReasonForDelay").delete_all
  	CategoryCodeType.where(category: "ExternalReasonForDelay").delete_all  	
  end
end
