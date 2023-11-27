class SupplementaryServiceOrder < ActiveRecord::Migration
  def up
    add_column :service_categories, :category_type, :string, limit: 20 unless column_exists?(:service_categories, :category_type)
    add_column :provided_services, :provided_to_customer,  :boolean unless column_exists?(:provided_services, :provided_to_customer)
    add_column :provided_services, :provided_by_vendor, :boolean unless column_exists?(:provided_services, :provided_by_vendor)
    add_column :provided_services, :billed_to_customer, :boolean unless column_exists?(:provided_services, :billed_to_customer)
    add_column :provided_services, :billed_by_vendor, :boolean unless column_exists?(:provided_services, :billed_by_vendor)
    unless table_exists?(:service_items)
      create_table :service_items do |t|
        t.string      :name, limit: 50
        t.string      :display_name, limit: 50
        t.string      :description, limit: 255
        t.string      :unit_type, limit: 20
        t.references  :company
        t.integer     :service_item_category_id
        t.boolean     :active
        t.userstamps
        t.timestamps
      end
    add_index :service_items, :company_id
    end
    unless table_exists?(:supplementary_service_orders)
      create_table :supplementary_service_orders do |t|
        t.references  :company
        t.references  :service
        t.references  :service_provider
        t.references  :customer
        t.references  :facility
        t.references  :provided_for, polymorphic: true
        t.references  :executed_facility
        t.string      :status, limit: 20 
        t.datetime    :applicable_start_date
        t.datetime    :applicable_end_date
        t.datetime    :billing_date
        t.datetime    :start_date
        t.datetime    :requested_completion_date
        t.datetime    :expected_completion_date
        t.datetime    :actual_completion_date
        t.string      :customer_reference, limit: 50
        t.string      :vendor_reference, limit: 50
        t.string      :ref_1, limit: 255
        t.string      :ref_2, limit: 255
        t.string      :ref_3, limit: 255
        t.string      :ref_4, limit: 255
        t.string      :ref_5, limit: 255
      end
    add_index :supplementary_service_orders, [:company_id, :facility_id]
    end
    unless table_exists?(:supplementary_service_order_lines)
      create_table :supplementary_service_order_lines do |t|
        t.references  :service_item
        t.references  :supplementary_service_order
        t.decimal     :units, precision: 12, scale: 3
        t.decimal     :units_completed, precision: 12, scale: 3
        t.string      :unit_type, limit: 20
      end
    add_index :supplementary_service_order_lines, :supplementary_service_order_id, name: :supplementary_so_lines_so_id
    end
    add_column :rating_rules, :facility_id, :integer unless column_exists?(:rating_rules, :facility_id)
    unless table_exists?(:supplementary_service_order_bills)
      create_table :supplementary_service_order_bills do |t|
        t.references  :supplementary_service_order
        t.references  :service_provider
        t.references   :customer
      end
    add_index :supplementary_service_order_bills, [:supplementary_service_order_id, :service_provider_id, :customer_id], unique: true, name: :idx_supplementary_so_bills_so_id_sp_customer_id
    add_index :supplementary_service_order_bills, [:supplementary_service_order_id, :customer_id], name: :idx_supplementary_so_bills_so_id_customer_id
    end
    ServiceCategory.where('name != ?', ServiceCategory::TRANSPORTATION).map(&:destroy)
    ServiceCategory.where(name: ServiceCategory::TRANSPORTATION).update_all(category_type: ServiceCategory::TYPE_TRANSPORTATION) 
    ServiceCategory.create({name: ServiceCategory::GENERIC_SUPPLEMENTARY, category_type: ServiceCategory::TYPE_SUPPLEMENTARY})
    ServiceCategory.create({name: ServiceCategory::TRANS_SUPPLEMENTARY, category_type: ServiceCategory::TYPE_SUPPLEMENTARY})
    ServiceCategory.create({name: ServiceCategory::VEHICLE_SUPPLEMENTARY, category_type: ServiceCategory::TYPE_SUPPLEMENTARY})
  end

  def down
    remove_column :provided_services, :provided_to_customer if column_exists?(:provided_services, :provided_to_customer)
    remove_column :provided_services, :provided_by_vendor if column_exists?(:provided_services, :provided_by_vendor)
    remove_column :provided_services, :billed_to_customer if column_exists?(:provided_services, :billed_to_customer)
    remove_column :provided_services, :billed_by_vendor if column_exists?(:provided_services, :billed_by_vendor)
    drop_table :service_items if table_exists?(:service_items)
    drop_table :supplementary_service_orders if table_exists?(:supplementary_service_orders)
    drop_table :supplementary_service_order_lines if table_exists?(:supplementary_service_order_lines)
    drop_table :supplementary_service_order_bills if table_exists?(:supplementary_service_order_bills)
    remove_column :rating_rules, :facility_id if column_exists?(:rating_rules, :facility_Id)
    ServiceCategory.where(name: [ServiceCategory::GENERIC_SUPPLEMENTARY, ServiceCategory::TRANS_SUPPLEMENTARY, ServiceCategory::VEHICLE_SUPPLEMENTARY]).map(&:destroy)
    ServiceCategory.create({name: ServiceCategory::WAREHOUSING})
    ServiceCategory.create({name: ServiceCategory::PRODUCTS})
    ServiceCategory.create({name: ServiceCategory::PEOPLE})
    ServiceCategory.create({name: ServiceCategory::MAINTENANCE})
    remove_column :service_categories, :category_type if column_exists?(:service_categories, :category_type)
  end
end
