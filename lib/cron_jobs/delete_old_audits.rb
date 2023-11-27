#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

puts "**************************"
puts "deleting 16 months old audits.."
puts "started at #{Time.current}"
puts Audited::Adapters::ActiveRecord::Audit.delete_all(["created_at <= ?", 16.months.ago])
puts "ended at #{Time.current}"
puts "**************************"
