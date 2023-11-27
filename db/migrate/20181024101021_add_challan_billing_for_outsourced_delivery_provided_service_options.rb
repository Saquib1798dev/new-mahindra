class AddChallanBillingForOutsourcedDeliveryProvidedServiceOptions < ActiveRecord::Migration
  def up
  	unless column_exists?(:provided_service_options,:challan_billing_for_outsourced_delivery)
  		add_column :provided_service_options, :challan_billing_for_outsourced_delivery, :boolean, default: nil
  	end
  end

  def down
  	if column_exists?(:provided_service_options,:challan_billing_for_outsourced_delivery)
  		remove_column :provided_service_options, :challan_billing_for_outsourced_delivery
  	end
  end
end
