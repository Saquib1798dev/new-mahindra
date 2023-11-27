class UpdateShipperIdsOnDeliverySavedReport < ActiveRecord::Migration
  def up
    SavedReport.where(base_report_name: "Shipment and Delivery Detail Report").each do |sr|
      template = JSON.parse(sr.report_template).try(:to_h)
      if template["shipper_id"].present?
        template["shipper_ids"] = [template["shipper_id"]].reject(&:blank?)
        template = template.remove("shipper_id")
        sr.report_template = template.to_json
        sr.save
      end
    end
  end

  def down
    SavedReport.where(base_report_name: "Shipment and Delivery Detail Report").each do |sr|
      template = JSON.parse(sr.report_template).try(:to_h)
      if template["shipper_ids"].present?
        template["shipper_id"] = template["shipper_ids"].to_a.flatten.compact.try(:first)
        template = template.remove("shipper_ids")
        sr.report_template = template.to_json
        sr.save
      end
    end
  end
end
