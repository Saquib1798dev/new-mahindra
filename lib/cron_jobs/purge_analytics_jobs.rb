#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

puts "**************************"
puts "Purgining Analytics Jobs --- START ----"
puts "Start time: #{Time.current}"
DELETE_OLDER_THAN = (ARGV[0].presence || 5).to_i
BATCH_SIZE = (ARGV[1].presence || 1000).to_i
max_id = AnalyticsJob.where("created_at < ?", DateTime.now - DELETE_OLDER_THAN.days).maximum(:id)
puts "max id is #{max_id}"
puts "Rails env is #{Rails.env}"
loop_count = 0
loop do
  batch_ids = AnalyticsJob.where("id < ? ", max_id).where(status: ["p", "q"]).select("distinct batch_id").limit(BATCH_SIZE).pluck(:batch_id)
  number_of_deleted_records = AnalyticsJob.delete_all(batch_id: batch_ids)
  puts "#{loop_count += 1}: Deleted #{batch_ids.size} batch ids and #{number_of_deleted_records} rows" 
  break if batch_ids.size < 0.75 * BATCH_SIZE
end
puts "End time: #{Time.current}"
puts "Purgining Analytics Jobs --- END ----"
puts "**************************"

