# #!/usr/bin/env ruby
# # frozen_string_literal: true

# require 'bundler/setup'       # make gems available
# require 'sidekiq/api'
# require 'redis'

# IDLE_TIMEOUT = 120
# TEMP_TAG     = 'temp-instance'
# KEY_PREFIX   = 'sidekiq:last_active:'

# puts "[TempKiller] starting at #{Time.now}"          # <-- ADDED

# redis      = Redis.current
# now        = Time.now.to_i
# kill_count = 0                                       # <-- ADDED

# Sidekiq::ProcessSet.new.each do |p|
#   next unless p['tag']&.start_with?(TEMP_TAG)

#   key  = "#{KEY_PREFIX}#{p['identity']}"
#   busy = p['busy'].to_i

#   if busy.positive?
#     redis.set(key, now)
#     next
#   end

#   last = redis.get(key)&.to_i || now
#   idle = now - last
#   next unless idle >= IDLE_TIMEOUT

#   pid = p['pid'].to_i
#   puts "[TempKiller] TERM #{pid} idle #{idle}s"
#   begin
#     Process.kill('TERM', pid)
#     kill_count += 1
#   rescue Errno::ESRCH
#   ensure
#     redis.del(key)
#   end
# end

# puts "[TempKiller] finished; #{kill_count} processes terminated"   # <-- ADDED
