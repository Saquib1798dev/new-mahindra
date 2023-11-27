class CanRequestRto < ActiveRecord::Migration
  def up
  	  	CompanyPrivilege.create(name: "can_request_rto", description: "Can Request RTO", privilege_classification: "Consignments")
  end

  def down
  		CompanyPrivilege.where(name: "can_request_rto", description: "Can Request RTO", privilege_classification: "Consignments").map(&:destroy)
  end
end
