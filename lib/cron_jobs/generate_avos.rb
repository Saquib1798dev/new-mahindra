#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")
Rails.env ||= ActiveSupport::StringInquirer.new('test')

AttachedVehicle.active.each do |av|
  puts "generating avo for Attached Vehicle ID #{av.id}"
  av.generate_attached_vehicle_order
end

AttachedVehicleOrder.create_or_destroy_cost_revenue
