class AddTableApiMetadataSummary < ActiveRecord::Migration
  def up
    create_table "api_metadata_summaries" do |t|
      t.integer :shipx_customer_id
      t.date    :date
      t.string  :controller
      t.string  :action
      t.integer :response_http_code
      t.integer :count
      t.decimal :avg_response_time,  precision: 12, scale: 5
      t.timestamps
      t.userstamps
    end
  end

  def down
    drop_table "api_metadata_summaries"
  end
end
