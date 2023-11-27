#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

puts "**************************"
puts "Auto Suspend Expired Users --- START ----"
puts "Start time: #{Time.current}"
SUSPEND_OLDER_THAN = (ARGV[0].presence || 5).to_i

puts "Rails env is #{Rails.env} And SUSPEND_OLDER_THAN #{ARGV[0]} days"

User.where("api_key is null AND password_expire_date < ?", DateTime.now - SUSPEND_OLDER_THAN.days).map do |u|
  u.is_disabled = true
  u.disabled_at = Time.current
  u.disable_reason = "Password expired"
  u.save!
end

puts "End time: #{Time.current}"
puts "Auto Suspend Expired Users --- END ----"
puts "**************************"
