#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

puts "setting primary_user_id..."
i, j = 0, 0
Facility.all.each do |f| 
  i = i + 1
  u = f.primary_facility_user || f.old_relationship_users.first # Take the first user if there's no primary_facility_user
  if u
    f.update_attribute(:primary_user_id, u.id)
    j = j + 1
  else
    puts "no primary user for facility id " + f.id.to_s
  end
end
puts "**************************"
puts "Total facility records: " + i.to_s
puts "Records modified: " + j.to_s
puts "**************************"

=begin
puts "setting primary_facility_id..."
i, j = 0, 0
User.all.each do |u| 
  i = i + 1
  if u.facility_id
    u.update_attribute(:primary_facility_id, u.facility_id)
    j = j + 1
  else
    puts "no primary facility for user id " + u.id.to_s
  end
end
puts "**************************"
puts "Total facility records: " + i.to_s
puts "Records modified: " + j.to_s
puts "**************************"
=end
