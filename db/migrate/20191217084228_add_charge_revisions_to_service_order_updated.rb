class AddChargeRevisionsToServiceOrderUpdated < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.where(description: "Can Revise Vendor Charges", privilege_classification: "Revision").last
    cp.update_attributes(privilege_classification: "Service Orders") if cp.present?
    cp = CompanyPrivilege.where(description: "Can Revise Customer Charges", privilege_classification:"Revision").last
    cp.update_attributes(privilege_classification:"Service Orders") if cp.present?
  end

  def down
    cp = CompanyPrivilege.where(description: "Can Revise Vendor Charges",
                                privilege_classification: "Service Orders").last
    cp.update_attributes(description: "Can Revise Vendor Charges",
                         privilege_classification: "Revision") if cp.present?
    cp = CompanyPrivilege.where(description: "Can Revise Customer Charges",
                                privilege_classification: "Service Orders").last
    cp.update_attributes(description: "Can Revise Customer Charges",
                         privilege_classification: "Revision") if cp.present?
  end
end
