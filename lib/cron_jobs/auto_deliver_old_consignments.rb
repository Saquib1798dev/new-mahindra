#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

puts "**************************"
puts "Automatically delivery updates for old consignments"
puts "started at #{Time.current}"

########### config
lead_days = ENV["LEAD_DAYS"].to_i
lead_days = 525 if lead_days <= 0
@old_date = lead_days.days.ago
company_ids = [974]
#####################

@modification_allowed_date = 2.months.ago
@auto_closed_lrs = []

def get_conditions(company_id)
  Array.new.tap do |conditions|
    conditions[0] = 'shipper_id = ? and state in (?, ?, ?) and ready_for_pickup_at < ?'
    conditions << company_id << Lr::CREATED << Lr::PICKUP_RECORDED << Lr::DISPATCHED << @old_date
  end
end

def set_attrs(_lr)
  _lr.delivered_at = _lr.ready_for_pickup_at + 60.days
  _lr.delivered_to_contact_name = 'SYSTEM'
  _lr.vehicle_arrived_at_destination_at = _lr.delivered_at if _lr.is_full_load
  _lr.delivered_at_location = _lr.is_drop_to_door ? _lr.area_and_city(Lr::CONSIGNEE) : _lr.serving_facility_at_destination.try(:print_name)
  _lr.delivery_notes = "Auto-delivered by system"
  _lr.lr_contents.each { |content| content.units_delivered = content.units }
  _lr.barcoded_items.each { |barcode| barcode.received = true }
end

company_ids.each do |company_id|
  Lr.find_each(:batch_size=>100, :conditions => get_conditions(company_id)) do |lr|
    next if lr.updated_at > @modification_allowed_date
    set_attrs(lr)
    lr.record_pod_and_update ?  @auto_closed_lrs << lr.id : 
                      puts("auto deliver for #{lr.id} failed: #{lr.errors.full_messages.join(",")}")
  end
end


puts "Lrs closed: #{@auto_closed_lrs.inspect}"
puts "finished auto delivery update of lrs"
puts "ended at #{Time.current}"
puts "**************************"
