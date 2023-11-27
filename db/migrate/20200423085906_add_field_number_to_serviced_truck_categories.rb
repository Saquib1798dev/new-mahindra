class AddFieldNumberToServicedTruckCategories < ActiveRecord::Migration
  def change
    add_column :serviced_truck_categories, :seal_number_count, :integer, default: 0 unless column_exists?(:serviced_truck_categories, :seal_number_count)
    tc_ids = TruckCategory.includes(:truck_type).where('truck_types.name = ?', 'CLOSED').map(&:id)
    ServicedTruckCategory.where(truck_category_id: tc_ids).update_all(seal_number_count: 1)
  end
end
