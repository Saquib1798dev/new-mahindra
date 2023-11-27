#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")
require Rails.root.to_s + '/lib/shipx/core_ext'

Rails.env ||= ActiveSupport::StringInquirer.new('development')

unless ARGV.size == 1
  puts "Usage: #{$0} <file.psv>"
  exit
end

filename = ARGV.shift

# format: code|name|taluk|district|state

DELIM = '|'
File.open(filename, "r") do |file|
  line = file.gets
  format = line.split(DELIM)
  format.each do |column|
    column.sanitize!
    column.downcase!
    column.gsub!(" ", "_")
  end

  unless format[0] == "code" && format[1] == "name" && format[2] == "taluk" && format[3] == "district" && format[4] == "state"
    puts "format header doesn't match"
    exit
  end

  PinCode.transaction do
    while line = file.gets
      next if line.sanitize!.blank?
      code, name, taluk, district, state = line.split(DELIM)
      name.sanitize!
      code.sanitize!
      taluk.sanitize!
      district.sanitize!
      state.sanitize!

      PinCode.create!(:name => name,
                     :code => code,
                     :taluk => taluk,
                     :district => district,
                     :state => state)
    end
  end
end
