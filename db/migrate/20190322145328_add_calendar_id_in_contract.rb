class AddCalendarIdInContract < ActiveRecord::Migration
  def up
  	add_column :contracts, :calendar_id, :integer
  end

  def down
  	remove_column :contracts, :calendar_id
  end
end
