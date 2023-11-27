class ChangeClassificationCanSplitConsignment < ActiveRecord::Migration
  def up
  	ct_cpid = CompanyPrivilege.find_by_name("can_split_draft_consignment")
  	ct_cpid.update_attributes(privilege_classification: "Consignments")
  end
end
