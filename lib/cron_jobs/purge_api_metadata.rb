#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

puts "**************************"
puts "Purgining ApiMetadata record --- START ----"
puts "Start time: #{Time.current}"
DELETE_OLDER_THAN = (ARGV[0].presence || 90).to_i
BATCH_SIZE = (ARGV[1].presence || 1000).to_i
puts "Rails env is #{Rails.env}"
loop_count = 0
loop do
  ids = ApiMetadata.where("created_at < ?", DateTime.now - DELETE_OLDER_THAN.days).limit(BATCH_SIZE).pluck(:id)
  number_of_deleted_records = ApiMetadata.delete_all(id: ids)
  puts "Found #{ids.size} Deleted  #{number_of_deleted_records} rows"
  break if ids.size < 0.75 * BATCH_SIZE 
end
puts "End time: #{Time.current}"
puts "Purgining ApiMetadata records --- END ----"
puts "**************************"
