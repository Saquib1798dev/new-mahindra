class CreateRevisionRequestHeaders < ActiveRecord::Migration
  def change
    create_table :revision_request_headers do |t|
      t.integer :entityable_id
      t.integer :entityable_type
      t.userstamps
      t.timestamps
    end
  end
end
