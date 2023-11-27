class AddReviseEtaRequiredColumn < ActiveRecord::Migration
  def up
  	add_column :provided_services, :auto_recompute_eta, :boolean, default: false unless column_exists?(:provided_service_options, :auto_recompute_eta)
  	add_column :companies, :compute_google_based_eta, :boolean, default: false unless column_exists?(:companies, :compute_google_based_eta)
  	add_column :companies, :unloading_hours, :float unless column_exists?(:companies, :unloading_hours)
  	add_column :facilities, :unloading_hours, :float unless column_exists?(:facilities, :unloading_hours)
  end

  def down
  	remove_column :provided_services, :auto_recompute_eta if column_exists?(:provided_service_options, :auto_recompute_eta)
  	remove_column :companies, :compute_google_based_eta if column_exists?(:companies, :compute_google_based_eta)
  	remove_column :companies, :unloading_hours if column_exists?(:companies, :unloading_hours)
  	remove_column :facilities, :unloading_hours if column_exists?(:facilities, :unloading_hours)
  end
end
