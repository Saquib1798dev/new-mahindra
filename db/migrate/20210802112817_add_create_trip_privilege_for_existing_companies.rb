class AddCreateTripPrivilegeForExistingCompanies < ActiveRecord::Migration
  def up
		cp_create_trip = CompanyPrivilege.where(name: 'can_create_trip', privilege_classification: 'Manifests').first
		cp_create_trip = CompanyPrivilege.create!(name: 'can_create_trip', description: 'Can Create Trip', privilege_classification: 'Manifests') if cp_create_trip.blank?

		cp = CompanyPrivilege.where(name: 'manage_manifests', privilege_classification: 'Manifests').last

		scp_ids  = SubscribedCompanyPrivilege.where(company_privilege_id: cp.id).map(&:company_id).uniq
		sp_ids = SubscribedPrivilege.where(privilege_id: cp.id).map(&:privilege_group_id).uniq

		scp_ids.map{ |scp_id| SubscribedCompanyPrivilege.create!(company_id: scp_id, company_privilege_id: cp_create_trip.id) unless SubscribedCompanyPrivilege.where(company_id: scp_id, company_privilege_id: cp_create_trip.id).present? }
		sp_ids.map{ |sp_id| SubscribedPrivilege.create!(privilege_group_id: sp_id, privilege_id: cp_create_trip.id, privilege_type: "CompanyPrivilege") unless SubscribedPrivilege.where(privilege_group_id: sp_id, privilege_id: cp_create_trip.id).present? }
  end

  def down
  	cp = CompanyPrivilege.where(name: 'can_create_trip', privilege_classification: 'Manifests').first
  	if cp.present?
  		SubscribedCompanyPrivilege.where(company_privilege_id: cp.id).map(&:destroy)
  		SubscribedPrivilege.where(privilege_id: cp.id).map(&:destroy)
  	end
  end
end
