class CreateCheckListResponseHeaders < ActiveRecord::Migration
  def change
    create_table :check_list_response_headers do |t|
      t.integer :check_list_header_id
      t.string :response_type
      t.integer :response_type_id
      t.userstamps
      t.timestamps
    end
  end
end
