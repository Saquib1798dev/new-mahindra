class PrivilegeToMarkConsignmentSpotProcurement < ActiveRecord::Migration
  def up
    existing_privilege = CompanyPrivilege.where(name: 'can_mark_as_market_vehicle').last

    spot_procurement = CompanyPrivilege.where(name: 'can_mark_as_spot_procurement').last

    spot_procurement = CompanyPrivilege.create(name: 'can_mark_as_spot_procurement', description: 'Can Mark as Spot Procurement', privilege_classification: 'Consignments') unless spot_procurement.present?

    if existing_privilege.present? && spot_procurement.present?
      existing_privilege.subscribed_company_privileges.map(&:company).each do |_company|
        SubscribedCompanyPrivilege.create(company_id: _company.id, company_privilege_id: spot_procurement.id) unless SubscribedCompanyPrivilege.where(company_id: _company.id, company_privilege_id: spot_procurement.id).present?
      end
      
      existing_privilege.subscribed_privileges.each do |subscribed_privilege|
        SubscribedPrivilege.create(privilege_group_id: subscribed_privilege.privilege_group_id, privilege_id: spot_procurement.id, privilege_type: "CompanyPrivilege") unless SubscribedPrivilege.where(privilege_group_id: subscribed_privilege.privilege_group_id, privilege_id: spot_procurement.id, privilege_type: "CompanyPrivilege").present?
      end
    end
  end

  def down
    CompanyPrivilege.find_by_name("can_mark_as_spot_procurement").try(:destroy)
  end
end
