class TripSchdulePerformanceSavedReport < ActiveRecord::Migration
  def up
    SavedReport.where("referer like ?", '%trip_schedule_performance_report_enhanced%').each do |sr|
      a = ActiveSupport::JSON.decode(sr.report_template)
      case a["lane_type"]
        when "pickup" then (a["pickup_lane_type"] = 'true')
        when "line_haul" then (a["line_haul_lane_type"] = 'true')
        when "feeder" then (a["feeder_lane_type"] = 'true')
        when "delivery" then (a["delivery_lane_type"] = 'true')
        else (a["delivery_lane_type"] = 'true'; a["pickup_lane_type"] = 'true'; a["line_haul_lane_type"] = 'true'; a["feeder_lane_type"] = 'true')
      end
      a.delete_if{|k,v| k == "lane_type" }
      sr.update_attributes(report_template: ActiveSupport::JSON.encode(a))
    end
  end
end
