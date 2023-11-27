class PrivilegeForReconcileDetailAdditionalRef < ActiveRecord::Migration
def up
    CompanyPrivilege.create(description: 'Can Manage Reconcile Detail Additional References' , name: 'manage_reconcile_detail_additional_ref', privilege_classification: 'Freight Billing')
  end

  def down
    CompanyPrivilege.where(name: 'manage_reconcile_detail_additional_ref', privilege_classification: 'Freight Billing').map(&:destroy)
  end
end
