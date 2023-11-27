class CompanyPrivilegeForEditSpecialService < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: 'can_edit_special_service_on_consignments', description: 'Can edit special service on consignments', privilege_classification: 'Consignments') unless CompanyPrivilege.find_by_name("can_edit_special_service_on_consignments").present? 

    edit_special_service = CompanyPrivilege.where(name: 'can_edit_special_service_on_consignments', privilege_classification: 'Consignments').last
    edit_service = CompanyPrivilege.where(name: 'can_edit_service_on_consignments', privilege_classification: 'Consignments').last

    if edit_special_service.present? && edit_service.present?
      edit_service.subscribed_company_privileges.map(&:company).each do |_company|
        SubscribedCompanyPrivilege.create(company_id: _company.id, company_privilege_id: edit_special_service.id) unless SubscribedCompanyPrivilege.where(company_id: _company.id, company_privilege_id: edit_special_service.id).present?
      end
    
      edit_service.subscribed_privileges.each do |subscribed_privilege|
        SubscribedPrivilege.create(privilege_group_id: subscribed_privilege.privilege_group_id, privilege_id: edit_special_service.id, privilege_type: "CompanyPrivilege") unless SubscribedPrivilege.where(privilege_group_id: subscribed_privilege.privilege_group_id, privilege_id: edit_special_service.id, privilege_type: "CompanyPrivilege").present?
      end
    end
  end

  def down
    CompanyPrivilege.find_by_name("can_edit_special_service_on_consignments").try(:destroy)
  end
end
