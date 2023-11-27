class CreateInternalOrders < ActiveRecord::Migration
  def up
    add_column :facilities, :accounting_code, :string
  	add_column :contracts, 	:internal_order_id, :integer

  	create_table :internal_orders do |t|
      t.string    	:number, limit: 50
      t.string     	:description
      t.string     	:status, limit: 25
			t.integer     :customer_id
			t.integer     :vendor_id
      t.date     		:start_date
      t.date     		:end_date
			t.string      :service_category_name
			t.integer     :provided_service_id
      t.string     	:profit_center
			t.string      :cost_center
			t.string      :business_area
			t.integer     :invoice_facility_id
			t.string      :invoice_facility_name
			t.string      :invoice_facility_state
			t.string      :plant
			t.string      :branch_name
			t.string      :location_name
      t.string     	:controlling_area
			t.string      :delivery_address
      t.string     	:company_code, limit: 25
      t.string     	:project_manager_name
      t.string     	:order_type
      t.string     	:order_category
			t.string      :statistical
			t.string      :primary_vertical
			t.string      :secondary_vertical
			t.string      :network_vertical
			t.string      :industry
			t.string      :opportunity
			t.string      :group
			t.string      :group_extension
			t.string      :cluster
			t.string      :tax_classification_for_output_services
      t.userstamps
      t.timestamps
    end

    add_index :internal_orders, [:number, :customer_id]
  end

  def down
  	remove_column :facilities, :accounting_code
  	remove_column :contracts,  :internal_order_id
  	drop_table :internal_orders
  end
end
