#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

# Do all this before running new migrations.
puts "Deleting all AIR quotes..."
Quote.find_all_by_mode('AIR').each { |q| q.delete}
puts "Deleting all SEA quotes..."
Quote.find_all_by_mode('SEA').each { |q| q.delete}

puts "Deleting consignment contents without any parent quote..."
ConsignmentContent.all.select { |c| c if c.quote.nil? }.each { |c| c.delete }


puts "Deleting freight forwarders..."
sp_ids = [21,23,33,34,82,83,85,91,93,94,122,169,330,374,378,383,384,387,389,391,396,400]
ServiceProvider.all.select { |s| s unless sp_ids.include?(s.id) }.each { |s| s.delete }

puts "Deleting rejected shippers..."
Shipper.find_all_by_state("rejected").each { |s| s.delete }
puts "Deleting rejected service providers..."
ServiceProvider.find_all_by_state("rejected").each { |s| s.delete }

puts "Deleting zombie facilities..."
Facility.all.select { |f| f if f.company.nil? }.each { |f| f.delete }
puts "Deleting zombie users..."
User.all.select { |u| u if u.facility.nil? }.each { |u| u.delete }


puts "Fixing facility data..."
f = Facility.find_by_id(449)
f.company.users.each { |u| u.delete } if f.present?
f.company.delete if f.present?
f.delete if f.present?

Facility.find_by_id(21).update_attribute(:phone_number, "919999999999")
Facility.find_by_id(56).update_attribute(:phone_number, "03332547557")
Facility.find_by_id(22).update_attributes(:city => "Kolkata", :pin => "700034")
Facility.find_by_id(80).update_attribute(:city, "Mahuwa")
Facility.find_by_id(136).update_attribute(:city, "Kalyani, West Bengal")
Facility.find_by_id(281).update_attribute(:city, "Malout, Punjab")
Facility.find_by_id(388).update_attribute(:city, "Yamunanagar, Haryana")
Facility.find_by_id(403).update_attribute(:city, "Singrauli, Madhya Pradesh")



puts "Fixing city data..."
c = City.find_by_name("North and Middle Andaman")
c.update_attribute(:name, "North Andaman") if c.present?
# Middle Andaman does give any lat-lng when used in this format "Middle Andaman,
# Andaman and Nicobar, India - but works well as "Middle Andaman, India"
puts "Complete!"

