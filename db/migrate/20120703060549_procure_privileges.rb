class ProcurePrivileges < ActiveRecord::Migration
  @new_permissions = ['procure_against_consignment', 'procure_against_manifest', 'procure_against_request', 'create_consignment_from_challan']

  def self.up
    add_column :transport_orders, :from_challan_id, :integer, :null => true

    CompanyPrivilege.transaction do 
      new_permission_ids = @new_permissions.map do |name|
                             cp = CompanyPrivilege.new(:name => name, :description => name.humanize, 
                                                         :created_at => Time.now, :updated_at => Time.now) 
                             cp.save!  
                             [name, cp.id]
                           end

      pac_id = new_permission_ids.select { |name, id| name == 'procure_against_consignment' }.first.last
      pam_id = new_permission_ids.select { |name, id| name == 'procure_against_manifest' }.first.last

      manage_procure = CompanyPrivilege.find_all_by_name('manage_procurements')
      manage_procure.each do |cp|
        SubscribedCompanyPrivilege.find_all_by_company_privilege_id(cp.id).each do |scp|
          [pac_id, pam_id].each do |pa_id|
            temp = scp.clone
            temp.company_privilege_id = pa_id
            temp.save!
          end
        end

        SubscribedPrivilege.find_all_by_privilege_id(cp.id).each do |sp|
          [pac_id, pam_id].each do |pa_id|
            temp = sp.clone
            temp.privilege_id = pa_id
            temp.save!
          end
        end
      end
    end
  end

  def self.down
    CompanyPrivilege.transaction do
      cp_ids =  @new_permissions.map { |name| CompanyPrivilege.find_by_name(name).try(:id) }.compact
      cp_ids.each do |cp_id|
        SubscribedCompanyPrivilege.find_all_by_company_privilege_id(cp_id).map(&:destroy)
        SubscribedPrivilege.find_all_by_privilege_id(cp_id).map(&:destroy)
        CompanyPrivilege.find_by_id(cp_id).destroy
      end
    end
    remove_column :transport_orders, :from_challan_id
  end
end
