#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

puts "expiring old vehicle availabilities.."
puts "started at #{Time.current}"
vehicle_availabilities = VehicleAvailability.where(:status => VehicleAvailability::DROPDOWN_STATUSES).where('expiry_date < ?', 1.day.ago)
vehicle_availability_ids = vehicle_availabilities.map(&:id)

puts "vehicle availablity ids are [#{vehicle_availability_ids.join(', ')}]"
puts VehicleAvailability.where(:id => vehicle_availability_ids).update_all(:status => VehicleAvailability::EXPIRED)

puts "finished expiring vehicle availabilities"
puts "ended at #{Time.current}"
puts "**************************"
