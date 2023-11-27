require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

_files = File.expand_path(File.dirname(__FILE__) + "/../../public/barcodes/*")

puts "**************************"
puts "deleting old barcode files."
puts "started at #{Time.now}"
Dir.glob(_files).each { |file| File.delete(file) if file.include?('.png') && File.ctime(file) < 3.days.ago}
puts "ended at #{Time.now}"
puts "**************************"
