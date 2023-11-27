class CanEditAttachedVehicle < ActiveRecord::Migration
 def up
      manage = CompanyPrivilege.find_by_name("manage_attached_vehicles")
      if manage.present?
        CompanyPrivilege.where(name: "can_view_attached_vehicles").map(&:destroy)
        manage.update_attributes(name: "can_view_attached_vehicles", description: "Can View Attached Vehicles", privilege_classification: "Vehicles")
        view = manage
      else
        view = CompanyPrivilege.create(name: "can_view_attached_vehicles")
        view = CompanyPrivilege.create(name: "can_view_attached_vehicles", description: "Can View Attached Vehicles", privilege_classification: "Vehicles") unless view.present?
      end

      edit = CompanyPrivilege.find_by_name("can_edit_attached_vehicle")
      edit = CompanyPrivilege.create(name: "can_edit_attached_vehicle", description: "Can Edit Attached Vehicle", privilege_classification: "Vehicles") unless edit.present?

      if view.present? && edit.present?
        SubscribedCompanyPrivilege.where(company_privilege_id: view.id).each do |subscribed|
          next if SubscribedCompanyPrivilege.where(company_id: subscribed.company_id, company_privilege_id: edit.id).present?
          SubscribedCompanyPrivilege.create(company_id: subscribed.company_id, company_privilege_id: edit.id)
        end
  
        SubscribedPrivilege.where(privilege_id: view.id).each do |subscribed|
          next if SubscribedPrivilege.where(privilege_group_id: subscribed.privilege_group_id, privilege_id: edit.id).present?
          SubscribedPrivilege.create(privilege_group_id: subscribed.privilege_group_id, privilege_id: edit.id)
          end
    end
  end

  def down
      edit = CompanyPrivilege.find_by_name("can_edit_attached_vehicle")
      if edit.present?
        SubscribedPrivilege.where(privilege_id: edit.id).map(&:destroy)
        SubscribedCompanyPrivilege.where(company_privilege_id: edit.id).map(&:destroy)
        edit.destroy
    end
      view = CompanyPrivilege.find_by_name("can_view_attached_vehicles")
      view.update_attributes(name: "manage_attached_vehicles", description: "Can Manage Attached Vehicle") if view.present?
  end
end
