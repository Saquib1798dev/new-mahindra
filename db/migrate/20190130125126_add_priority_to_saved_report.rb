class AddPriorityToSavedReport < ActiveRecord::Migration
  def up
  	add_column :saved_reports, :priority, :integer, default: 100 unless column_exists?(:saved_reports, :priority)
  end
  def down
  	remove_column :saved_reports, :priority if column_exists?(:saved_reports, :priority)
  end
end
