class CreateRevisionRequestDetails < ActiveRecord::Migration
  def change
    create_table :revision_request_details do |t|
      t.integer :revision_request_header_id
      t.string :field_name
      t.string :field_id
      t.decimal :current_value, :precision => 12, :scale => 3
      t.decimal :requested_value, :precision => 12, :scale => 3
      t.userstamps
      t.timestamps
    end
  end
end
