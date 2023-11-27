class AddRequestableOriginFacility < ActiveRecord::Migration
  def self.up
   unless column_exists?(:transport_order_extensions, :manage_by_facility_id)
  	add_column :transport_order_extensions, :manage_by_facility_id, :integer 
   end
  end

  def down
  	if column_exists?(:transport_order_extensions, :manage_by_facility_id)
  	remove_column :transport_order_extensions, :manage_by_facility_id 
    end
  end
end
