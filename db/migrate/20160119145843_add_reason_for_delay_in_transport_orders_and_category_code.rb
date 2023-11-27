class AddReasonForDelayInTransportOrdersAndCategoryCode < ActiveRecord::Migration
  def up
  	add_column :transport_orders, :reason_for_delay_code_id,  :integer
  	['Road Block', 'Strike By Employees', 'Truck Break Down', 'Others'].each do |reason_code|
      CategoryCode.create!(name: reason_code, category: REASON_FOR_DELAY) unless CategoryCode.where(name: reason_code).exists?
    end
  end

  def down
  end
end
