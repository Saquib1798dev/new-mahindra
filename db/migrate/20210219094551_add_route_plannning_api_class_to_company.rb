class AddRoutePlannningApiClassToCompany < ActiveRecord::Migration
  def up
    add_column :companies, :route_planning_api_integration_class, :string unless column_exists?(:companies, :route_planning_api_integration_class)
  end

  def down
    remove_column :companies, :route_planning_api_integration_class if column_exists?(:companies, :route_planning_api_integration_class)
  end
end
