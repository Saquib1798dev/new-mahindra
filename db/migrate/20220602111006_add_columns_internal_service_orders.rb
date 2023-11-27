class AddColumnsInternalServiceOrders < ActiveRecord::Migration
  def up
    add_column "provided_services", "is_inter_branch", :boolean, default: false unless column_exists?(:provided_services, :is_inter_branch)
    
    add_column "supplementary_service_orders", "customer_facility_id", :integer unless column_exists?(:supplementary_service_orders, :customer_facility_id)  
  end

  def down
    remove_column "provided_services", "is_inter_branch" if column_exists?(:provided_services, :is_inter_branch)

    remove_column "supplementary_service_orders", "customer_facility_id" if column_exists?(:supplementary_service_orders, :customer_facility_id)
  end
end
