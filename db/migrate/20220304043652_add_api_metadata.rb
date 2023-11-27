class AddApiMetadata < ActiveRecord::Migration
  def self.up
    create_table "api_metadata", :force => true do |t|
      t.integer :user_id
      t.string :guid
      t.integer :shipx_customer_id
      t.string :request_tag
      t.string  :user_agent
      t.string :login_type 
      t.text :api_input
      t.integer :response_http_code
      t.string :api_error_code
      t.string :api_error_message
      t.string :client_ip
    end
  end      
      

  def self.down
    drop_table "api_metadata"
  end
end
