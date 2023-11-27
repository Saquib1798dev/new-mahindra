class AddPriviledgeUploadPodsToInternalConsignments < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create!(:name => 'can_upload_pods_to_internal_consignment', :description => 'Can Upload PODs to Internal Consignment', privilege_classification: 'PODs')
  end

  def down
  	CompanyPrivilege.find_by_name('can_upload_pods_to_internal_consignment').try(:destroy)
  end
end
