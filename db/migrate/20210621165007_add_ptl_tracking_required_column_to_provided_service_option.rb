class AddPtlTrackingRequiredColumnToProvidedServiceOption < ActiveRecord::Migration
  def up
  	add_column :provided_service_options, :ptl_tracking_required, :boolean, :default => false unless column_exists?(:provided_service_options, :ptl_tracking_required)
  end

  def down
  	remove_column :provided_service_options, :ptl_tracking_required if column_exists?(:provided_service_options, :ptl_tracking_required)
  end
end
