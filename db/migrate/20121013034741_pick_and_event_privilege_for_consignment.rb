require 'lib/shipx/db_migration_helper'
class PickAndEventPrivilegeForConsignment < ActiveRecord::Migration
  @new_privileges = [ {:name => 'record_events', :description => 'Can record event for consignment'}, 
                      {:name => 'record_pick',  :description => 'Can record pick for consignment'} ]


  def self.up
    CompanyPrivilege.transaction do 
      privileges = get_company_privileges(@new_privileges, create = true)
      view_consignment_id = CompanyPrivilege.find_by_name('view_consignments').id
      privileges.each { |p| copy_subscriptions(view_consignment_id, p.id) }
    end
  end

  def self.down
    CompanyPrivilege.transaction do
      privileges = get_company_privileges(@new_privileges, create = false)
      privileges.each do |cp|
        destroy_subscriptions(cp.id)
        CompanyPrivilege.find_by_id(cp.id).destroy
      end
    end
  end
end
