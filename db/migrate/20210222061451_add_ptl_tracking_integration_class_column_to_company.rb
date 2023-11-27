class AddPtlTrackingIntegrationClassColumnToCompany < ActiveRecord::Migration
  def up
    add_column :companies, :ptl_tracking_integration_class, :string unless column_exists?(:companies, :ptl_tracking_integration_class) 
  end

  def down
  	remove_column :companies, :ptl_tracking_integration_class if column_exists?(:companies, :ptl_tracking_integration_class)
  end
end
