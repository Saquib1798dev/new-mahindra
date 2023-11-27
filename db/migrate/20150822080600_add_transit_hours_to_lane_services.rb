class AddTransitHoursToLaneServices < ActiveRecord::Migration
  def change
    add_column "lane_services", "transit_hours", :integer
  end
end
