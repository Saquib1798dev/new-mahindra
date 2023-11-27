require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

_files = File.expand_path(File.dirname(__FILE__) + "/../../public/report_attachments/*")

puts "**************************"
puts "deleting old report files."
puts "started at #{Time.now}"
Dir.glob(_files).each { |file| File.delete(file) if file.include?('.zip') && File.ctime(file) < 2.day.ago}
puts "ended at #{Time.now}"
puts "**************************"
