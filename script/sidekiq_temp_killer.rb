#!/usr/bin/env ruby
# frozen_string_literal: true

require 'bundler/setup'       # make gems available
require 'sidekiq/api'
require 'redis'

IDLE_TIMEOUT = 120
TEMP_TAG     = 'temp-instance'
KEY_PREFIX   = 'sidekiq:last_active:'

puts "[TempKiller] starting at #{Time.now}"          # <-- ADDED

now        = Time.now.to_i
kill_count = 0                                       # <-- ADDED

Sidekiq::ProcessSet.new.each do |p|
  next unless p['tag']&.start_with?(TEMP_TAG)
  last_hb    = p['heartbeat'].to_i 
  idle_secs = now - last_hb
  busy      = p['busy'].to_i
  next unless busy.zero?
  next if idle_secs < IDLE_TIMEOUT
  pid = p['pid'].to_i
  puts "[TempKiller] TERM #{pid} heartbeat #{idle_secs}s ago"
  Process.kill('TERM', pid) rescue Errno::ESRCH
end

