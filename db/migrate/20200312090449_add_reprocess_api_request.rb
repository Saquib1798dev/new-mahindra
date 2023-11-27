class AddReprocessApiRequest < ActiveRecord::Migration
  def up
    unless table_exists?(:reprocessable_api_requests)
      create_table :reprocessable_api_requests do |t|
        t.string :controller_class, limit: 50
        t.string :action_name, limit: 50
        t.text :original_request, limit: 16.megabytes - 1
        t.text :last_request, limit: 16.megabytes - 1
        t.text   :last_params, limit: 16.megabytes - 1
        t.text :original_response, limit: 16.megabytes - 1
        t.text :last_response, limit: 16.megabytes - 1
        t.string :last_response_code, limit: 20
        t.string :state, limit: 20
        t.integer :user_id
        t.integer :company_id
        t.integer :reprocessed_by_user_id
        t.userstamps
        t.timestamps
      end
    end
  end

  def down
    drop_table :reprocessable_api_requests if table_exists?(:reprocessable_api_requests)
  end
end
