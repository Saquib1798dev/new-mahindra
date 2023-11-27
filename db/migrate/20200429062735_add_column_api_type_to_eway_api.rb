class AddColumnApiTypeToEwayApi < ActiveRecord::Migration
  def up
    add_column :eway_apis, :api_process_type, :string unless column_exists?(:eway_apis, :api_process_type)
  end

  def down
    remove_column :eway_apis, :api_process_type if column_exists?(:eway_apis, :api_process_type)
  end
end
