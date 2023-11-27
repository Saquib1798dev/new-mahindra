class Renameprivilliages < ActiveRecord::Migration
  def up
  	CompanyPrivilege.find_by_name("loading_supervisor").update_attributes(description:"Can Manage Dispatches")
  end

  def down
  end
end
