class AddColumnFilterDataJsonToEwayApiTable < ActiveRecord::Migration
  def up
    add_column :eway_apis, :filter_data_json, :text unless column_exists?(:eway_apis, :filter_data_json)
  end

  def down
    remove_column :eway_apis, :filter_data_json if column_exists?(:eway_apis, :filter_data_json)
  end
end
