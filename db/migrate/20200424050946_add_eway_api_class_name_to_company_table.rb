class AddEwayApiClassNameToCompanyTable < ActiveRecord::Migration
  def up
    add_column :companies, :eway_api_integration_class_name, :string unless column_exists?(:companies, :eway_api_integration_class_name)
  end

  def down
    remove_column :companies, :eway_api_integration_class_name if column_exists?(:companies, :eway_api_integration_class_name)
  end
end
