# require 'sidekiq/api'
# require 'redis'

# IDLE_TIMEOUT = 50 # seconds
# NAMESPACE = "sidekiq:last_active:"
# TEMP_TAG = "temp-instance"

# redis = Redis.new

# Sidekiq::ProcessSet.new.each do |process|
#   identity = process['identity']
#   pid = process['pid']
#   busy = process['busy'].to_i
#   tag = process['tag'] rescue nil

#   next unless tag == TEMP_TAG
#   key = "#{NAMESPACE}#{identity}"

#   now = Time.now.to_i

#   if busy > 0
#     # Update last active time if the worker is busy
#     redis.set(key, now)
#   else
#     # Fallback: set key if it doesn't exist
#     last_active = redis.get(key)
#     if last_active.nil?
#       redis.set(key, now)
#       next
#     end

#     idle_duration = now - last_active.to_i

#     if idle_duration > IDLE_TIMEOUT
#       puts "Killing idle Sidekiq TEMP process #{pid} (idle for #{idle_duration}s)"
#       begin
#         Process.kill("TERM", pid.to_i)
#         redis.del(key)
#       rescue Errno::ESRCH
#         puts "Process #{pid} already exited."
#         redis.del(key)
#       end
#     end
#   end
# end
