class PrivilegeForSupplementaryServiceOrder < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "manage_supplementary_service_orders",description: "Can manage Supplementary Service Orders", privilege_classification: "Service Orders") unless CompanyPrivilege.find_by_name("manange_supplementary_service_orders").present?
  	CompanyPrivilege.create(name: "view_supplementary_service_orders",description: "Can view Supplementary Service Orders", privilege_classification: "Service Orders") unless CompanyPrivilege.find_by_name("view_supplementary_service_orders").present?
  end

  def down
  	CompanyPrivilege.find_all_by_name(["manage_supplementary_service_orders", "view_supplementary_service_orders"] ).map(&:destroy)
  end
end
