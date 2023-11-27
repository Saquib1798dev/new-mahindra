class CanEditPaymentModeNew < ActiveRecord::Migration
  def up
    scaf_cp = CompanyPrivilege.find_by_name("can_edit_payment_mode").try(:id)
    sc_cp_id = CompanyPrivilege.find_by_name("edit_charges").try(:id)

    if sc_cp_id.present?
      SubscribedPrivilege.where(privilege_id: sc_cp_id).uniq(&:privilege_group_id).all.map do |sp|
        SubscribedPrivilege.create(privilege_group_id: sp.privilege_group_id, privilege_id: scaf_cp, privilege_type: "CompanyPrivilege")
      end
    end
  end

  def down
  end
end
