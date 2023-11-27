class AddTrackingIntegrationClassToCompany < ActiveRecord::Migration
  def change
    add_column :companies, :tracking_integration_class, :string
  end
end
