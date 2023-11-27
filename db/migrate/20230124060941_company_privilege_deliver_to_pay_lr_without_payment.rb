class CompanyPrivilegeDeliverToPayLrWithoutPayment < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(description: 'Can Deliver PTL To Pay Without Payment', name: 'can_deliver_ptl_topay_without_payment', privilege_classification: 'Consignments') unless CompanyPrivilege.where(name: "can_deliver_ptl_topay_without_payment").exists?
  end

  def down
    CompanyPrivilege.find_by_name('can_deliver_ptl_topay_without_payment').try(:destroy)
  end
end
