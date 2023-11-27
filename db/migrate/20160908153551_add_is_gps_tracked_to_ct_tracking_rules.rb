class AddIsGpsTrackedToCtTrackingRules < ActiveRecord::Migration
  def change
    add_column "ct_tracking_rules", "gps_tracked", :string, limit: 6, default: "both"
  end
end
