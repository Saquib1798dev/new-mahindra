class AddIndexToServiceOrderOnServiceProviderIdAndVendorReference < ActiveRecord::Migration
  def up
    add_index :supplementary_service_orders, [:service_provider_id, :vendor_reference], name: 'index_on_service_provider_id_and_vendor_reference'
  end

  def down
    remove_index :supplementary_service_orders, name: 'index_on_service_provider_id_and_vendor_reference'
  end
end