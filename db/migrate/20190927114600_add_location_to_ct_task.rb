class AddLocationToCtTask < ActiveRecord::Migration
 def up
  	add_column :ct_tasks, :location_id, :integer
  	add_column :ct_tasks, :location_name, :string
  end

  def down
  	remove_column :ct_tasks, :location_id
  	remove_column :ct_tasks, :location_name
  end
end
