class AddPriviledgeScanPodsToConsignments < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create!(:name => 'can_scan_pods_to_consignment', :description => 'Can Scan PODs to Consignment', privilege_classification: 'PODs')
  end

  def down
  	CompanyPrivilege.find_by_name('can_scan_pods_to_consignment').try(:destroy)
  end
end
