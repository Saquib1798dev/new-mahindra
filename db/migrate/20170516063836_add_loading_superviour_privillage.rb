class AddLoadingSuperviourPrivillage < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name:"loading_supervisor",description:"Loading Supervisor",privilege_classification:"Mobile - Browser")
  end

  def down
  	CompanyPrivilege.find_by_name("loading_supervisor").try(:destroy)
  end
end
