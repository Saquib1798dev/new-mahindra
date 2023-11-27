class RenameCanBeExecutedInShiftsToValidShifts < ActiveRecord::Migration
  def up
    rename_column :ct_tasks, :can_be_executed_in_shifts, :valid_shifts
  end

  def down
    rename_column :ct_tasks, :valid_shifts, :can_be_executed_in_shifts
  end
end
