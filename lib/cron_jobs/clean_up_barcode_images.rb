require 'fileutils'
require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

def file_age(name)
    (Time.now - File.ctime(name))/(24*3600)
end

puts "**************************"
puts "deleting 1 day old barcode images.."
puts "started at #{Time.current}"
BATCH_SIZE = (ARGV[0].presence || 1000).to_i
puts "Rails env is #{Rails.env}"
loop_count = 0
loop do
    one_day_older_files = Dir.glob("public/barcodes/*").first(BATCH_SIZE).select{|f| file_age(f) > 1 }
    one_day_older_files.each {|f| FileUtils.rm(f)}
    loop_count += 1
    break if one_day_older_files.count < 1
end

puts "ended at #{Time.current}"
puts "**************************"