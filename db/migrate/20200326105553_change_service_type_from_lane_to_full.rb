class ChangeServiceTypeFromLaneToFull < ActiveRecord::Migration
  def up
    ServicedState.where(service_type: ServicedState::SERVICE_TYPE_ONLY_LANE_CITIES).update_all(service_type: ServicedState::SERVICE_TYPE_FULL)
  end

  def down
  end
end
