require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

puts "**************************"
puts "Auto delete pod zips in async_requests created more than over a month --- START ----"
puts "Start time: #{Time.current}"
DELETE_OLDER_THAN = (ARGV[0].presence || 30).to_i
BATCH_SIZE = (ARGV[1].presence || 1000).to_i

deleted_records_count = 0

loop do
  async_requests = AsyncRequest.where(request: AsyncRequest::GENERATE_POD_ZIP).where("created_at < ?", DateTime.now - DELETE_OLDER_THAN.days).limit(BATCH_SIZE);
  async_requests.map(&:destroy)
  deleted_records_count += async_requests.size
  break if ids.size < 0.75 * BATCH_SIZE
end

puts "End time: #{Time.current}"
puts "Auto delete pod zips in async_requests created more than over a month --- END ---- size = #{deleted_records_count&.size}"
puts "**************************"
