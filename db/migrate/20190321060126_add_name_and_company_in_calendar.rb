class AddNameAndCompanyInCalendar < ActiveRecord::Migration
  def up
  	add_column :calendars, :name, :string
    add_column :calendars, :company_id, :integer
    add_column :calendars, :creator_id, :integer
    add_column :calendars, :updater_id, :integer
  end

  def down
  	remove_column :calendars, :name
  	remove_column :calendars, :company_id
  	remove_column :calendars, :creator_id
  	remove_column :calendars, :updater_id
  end
end
