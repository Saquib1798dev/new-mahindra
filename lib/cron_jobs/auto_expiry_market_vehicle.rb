#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

puts "**************************"
puts "Auto Expiry of Market Vehicle after 48 hours.."
puts "started script for Market Vehicle at #{Time.current}"

mvas = MarketVehicleAuth.where(status: MarketVehicleAuth::SENT_FOR_APPROVAL).where('created_at <= ?', 48.hours.ago)

MarketVehicleAuth.transaction do
  mvas.update_all(status: MarketVehicleAuth::REJECTED, rejected_notes: "Auto rejected")
  mvas.map{|mva| mva.request.requestable.events.create!(
                          event_type: Event::GENERAL,
                          event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(mva.try(:request).requestable.class.name, Event::GENERAL).try(:id),
                          occurred_at: Time.current,
                          description: "Market Vehicle Authorization- Auto rejected")}
  mvas.map{|mva| mva.ct_tasks.update_all(status: Ct::Task::CLOSED)}
end

puts "finished Market Vehicle Auto Expiry #{mvas.size} "
puts "ended task for Market Vehicle at #{Time.current}"
puts "**************************"
