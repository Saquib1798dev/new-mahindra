class AddPrivilegeForBulkReconcile < ActiveRecord::Migration
   def up
   	cp = CompanyPrivilege.where(name: "can_manage_bulk_reconcile",description: "Can Manage Bulk Reconcile", privilege_classification: "Freight Billing") 
  	CompanyPrivilege.create(name: "can_manage_bulk_reconcile",description: "Can Manage Bulk Reconcile", privilege_classification: "Freight Billing") unless cp.present?
  end

  def down
  	 CompanyPrivilege.find_all_by_name('can_manage_bulk_reconcile').map(&:destroy)
  end
end
