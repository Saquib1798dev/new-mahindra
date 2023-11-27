class SetValueToContractPriorityColumn < ActiveRecord::Migration
  def up
    Contract.where(priority: nil).update_all(priority: 9999)
  end

  def down
    Contract.where(priority: 9999).update_all(priority: nil)
  end
end
