class AddTrackingUrlSchemeToCompany < ActiveRecord::Migration
  def change
    add_column :companies, :tracking_url_scheme, :string
  end
end
