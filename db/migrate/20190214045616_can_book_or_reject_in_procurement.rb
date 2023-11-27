class CanBookOrRejectInProcurement < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "can_book_response_against_consignment", description: "Can Book Response Against Consignment", privilege_classification: "Consignments")
  	CompanyPrivilege.create(name: "can_reject_response_against_consignment", description: "Can Reject Response Against Consignment", privilege_classification: "Consignments")
  	
  	CompanyPrivilege.create(name: "can_book_response_against_manifest", description: "Can Book Response Against Manifest", privilege_classification: "Manifests")
  	CompanyPrivilege.create(name: "can_reject_response_against_manifest", description: "Can Reject Response Against Manifest", privilege_classification: "Manifests")
  end

  def down
  	CompanyPrivilege.where(name: "can_book_response_against_consignment", description: "Can Book Response Against Consignment", privilege_classification: "Consignments").map(&:destroy)
  	CompanyPrivilege.where(name: "can_reject_response_against_consignment", description: "Can Reject Response Against Consignment", privilege_classification: "Consignments").map(&:destroy)
  	
  	CompanyPrivilege.where(name: "can_book_response_against_manifest", description: "Can Book Response Against Manifest", privilege_classification: "Manifests").map(&:destroy)
  	CompanyPrivilege.where(name: "can_reject_response_against_manifest", description: "Can Reject Response Against Manifest", privilege_classification: "Manifests").map(&:destroy)
  end
end
