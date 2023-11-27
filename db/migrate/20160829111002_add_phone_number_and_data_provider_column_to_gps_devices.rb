class AddPhoneNumberAndDataProviderColumnToGpsDevices < ActiveRecord::Migration
  def change
    add_column :gps_devices, :phone_number, :string, :limit => 20
    add_column :gps_devices, :data_provider, :string, :limit => 64
    add_column :gps_devices, :reference_number, :string
  end
end
