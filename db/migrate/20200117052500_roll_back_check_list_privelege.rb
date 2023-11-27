class RollBackCheckListPrivelege < ActiveRecord::Migration
  def up
  	CompanyPrivilege.find_all_by_name('can_manage_checklists').last.try(:destroy)
  end

  def down
  end
end
