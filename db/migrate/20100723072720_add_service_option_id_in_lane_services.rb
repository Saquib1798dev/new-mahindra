class AddServiceOptionIdInLaneServices < ActiveRecord::Migration
  def self.up
    add_column :lane_services, :service_option_id, :integer
    LaneService.transaction do
      LaneService.all.each do |ls|
        ls.update_attributes!(:service_option_id => ls.provided_service_option.service_option_id)
      end
    end
  end

  def self.down
    remove_column :lane_services, :service_option_id
  end
end
