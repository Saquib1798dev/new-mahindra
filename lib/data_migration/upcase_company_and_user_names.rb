#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

puts "Upcase'ing company names..."
Company.all.each { |c| c.update_attribute(:name, c.name.upcase)}
puts "Upcase'ing user names..."
User.all.each { |u| u.update_attribute(:name, u.name.upcase)}
puts "Complete!"

