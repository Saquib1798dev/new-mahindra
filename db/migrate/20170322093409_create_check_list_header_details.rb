class CreateCheckListHeaderDetails < ActiveRecord::Migration
  def self.up
    create_table :check_list_header_details do |t|
      t.integer :check_list_header_id, null: false
      t.string :question
      t.string :response_type
      t.string :status
      
      t.timestamps
    end if !(ActiveRecord::Base.connection.table_exists? 'check_list_header_details' )
  end
  
  def self.down
  	drop_table :check_list_header_details
  end
end
