class AddPriviledgeEditPod < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create!(:name => 'edit_pod', :description => 'Edit POD', privilege_classification: 'PODs') 
  end

  def down
  	CompanyPrivilege.find_by_name('edit_pod').try(:destroy)
  end
end
