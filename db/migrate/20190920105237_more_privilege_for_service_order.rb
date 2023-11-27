class MorePrivilegeForServiceOrder < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "cancel_supplementary_service_orders",description: "Can cancel Supplementary Service Orders", privilege_classification: "Service Orders") unless CompanyPrivilege.find_by_name("cancel_supplementary_service_orders").present?
  	CompanyPrivilege.create(name: "execute_supplementary_service_orders",description: "Can execute Supplementary Service Orders", privilege_classification: "Service Orders") unless CompanyPrivilege.find_by_name("execute_supplementary_service_orders").present?
  end

  def down
  	CompanyPrivilege.find_all_by_name(["cancel_supplementary_service_orders", "execute_supplementary_service_orders"] ).map(&:destroy)
  end
end
