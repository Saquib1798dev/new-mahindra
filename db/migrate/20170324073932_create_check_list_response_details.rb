class CreateCheckListResponseDetails < ActiveRecord::Migration
  def change
    create_table :check_list_response_details do |t|
      t.integer :check_list_header_detail_id
      t.integer :check_list_response_header_id
      t.boolean :status, default: true
      t.string :response
      t.userstamps
      t.timestamps
    end
  end
end
