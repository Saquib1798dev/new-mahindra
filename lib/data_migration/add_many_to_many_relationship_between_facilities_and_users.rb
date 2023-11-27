#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

puts "creating many to many relationship between facilities and users"
i, j = 0, 0
User.all.each do |u| 
  i = i + 1
  if u.facility_id
    f = Facility.find_by_id(u.facility_id)
    if f.blank?
      puts "no facility found for user " + u.id.to_s + ", delete this user."
      next
    end

    unless u.facilities.include?(f)
      u.facilities << f
      j = j + 1
    end
  end
end
puts "**************************"
puts "Total facility records: " + i.to_s
puts "Records modified: " + j.to_s
puts "**************************"
