class AddPrivilegeForScheduleReport < ActiveRecord::Migration
  def up
    can_schedule_report = CompanyPrivilege.where(name: "can_schedule_report").first
    can_schedule_report = CompanyPrivilege.create(:name => "can_schedule_report", :description => "Can Schedule Reports", privilege_classification: "Reports") if can_schedule_report.blank?

    p_ids  = CompanyPrivilege.where(name: ["shipment_and_delivery_detail_report","ct_reports","revenue_report","consignment_monitoring_report"]).pluck(:id)
    c_ids  = SubscribedCompanyPrivilege.where(company_privilege_id: p_ids).map(&:company_id).uniq
    pg_ids = SubscribedPrivilege.where(privilege_id: p_ids).pluck(:privilege_group_id).uniq  
    c_ids.each { |c_id| SubscribedCompanyPrivilege.create!(company_id: c_id, company_privilege_id: can_schedule_report.id) unless SubscribedCompanyPrivilege.where(company_id: c_id, company_privilege_id: can_schedule_report.id).present? }
    pg_ids.each { |pg_id| SubscribedPrivilege.create!(privilege_group_id: pg_id, privilege_id: can_schedule_report.id, privilege_type: "CompanyPrivilege") unless SubscribedPrivilege.where(privilege_group_id: pg_id, privilege_id: can_schedule_report.id).present? }
  end

  def down
    CompanyPrivilege.find_by_name("can_schedule_report").try(:destroy)
  end
end
