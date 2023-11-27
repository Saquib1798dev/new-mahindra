class ChangeBaseReportNameForDeliveryReports < ActiveRecord::Migration
  def self.up
    SavedReport.find_all_by_base_report_name('Delivery Report').each{ |sr|
      sr.base_report_name = 'Shipment and Delivery Detail Report'
      sr.save!
    }
  end

  def self.down
    SavedReport.find_all_by_base_report_name('Shipment and Delivery Detail Report').each{ |sr|
      sr.base_report_name = 'Delivery Report'
      sr.save!
    }
  end
end
