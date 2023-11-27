class AddStiToQuotes < ActiveRecord::Migration
  def self.up
    rename_table :quotes, :requests
    add_column   :requests, :type, :string, :limit => 20
    Request.update_all(:type => 'Quote')
    rename_column :consignment_contents, :quote_id, :request_id
  end

  def self.down
    rename_column :consignment_contents, :request_id, :quote_id
    remove_column :requests, :type
    rename_table  :requests, :quotes
  end
end
