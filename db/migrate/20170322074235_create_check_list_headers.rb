class CreateCheckListHeaders < ActiveRecord::Migration
  def self.up
    create_table :check_list_headers do |t|
      t.string :name
      t.string :cl_type
      t.date :start_date
      t.date :end_date
      t.userstamps
      t.timestamps
    end if !(ActiveRecord::Base.connection.table_exists? 'check_list_headers' )
  end

  def self.down
  	drop_table :check_list_headers
  end
end
