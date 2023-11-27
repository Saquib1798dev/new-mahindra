class CreateManageLabelPrivilege < ActiveRecord::Migration
  def self.up
    CompanyPrivilege.create(:description => 'Manage Labels', :name => 'manage_labels', privilege_classification: "Consignments")
  end

  def self.down
    CompanyPrivilege.where(:description => 'Manage Labels', :name => 'manage_labels', privilege_classification: "Consignments").map(&:destroy)
  end
end
