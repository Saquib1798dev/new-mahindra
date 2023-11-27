class ChangeCanBookOrRejectInProcurement < ActiveRecord::Migration
  def change
  	CompanyPrivilege.where(name: "can_book_response_against_consignment", description: "Can Book Response Against Consignment", privilege_classification: "Consignments").map(&:destroy)
  	CompanyPrivilege.where(name: "can_reject_response_against_consignment", description: "Can Reject Response Against Consignment", privilege_classification: "Consignments").map(&:destroy)
  	
  	CompanyPrivilege.where(name: "can_book_response_against_manifest", description: "Can Book Response Against Manifest", privilege_classification: "Manifests").map(&:destroy)
  	CompanyPrivilege.where(name: "can_reject_response_against_manifest", description: "Can Reject Response Against Manifest", privilege_classification: "Manifests").map(&:destroy)
  end
end
