# require 'get_process_mem'

# class SidekiqAutoScaler
#   TEMP_INSTANCE_TAG = 'temp-instance'.freeze
#   INACTIVITY_TIMEOUT = 120 # seconds
#   MAX_INSTANCES = 4
#   LOCK_FILE_PATH = '/tmp/sidekiq_temp_scaler.lock'
#   LAUNCH_COOLDOWN = 30 # seconds
#   REDIS_KEY_PREFIX = "sidekiq_scaler".freeze

#   def self.redis
#     @redis ||= Redis.current
#   end

#   def self.launch_in_progress?
#     redis.exists?("#{REDIS_KEY_PREFIX}:launching")
#   end

#   def self.mark_launch_start
#     redis.setex("#{REDIS_KEY_PREFIX}:launching", LAUNCH_COOLDOWN, 1)
#   end

#   def self.launch_temp_instance
#     GC.start(full_mark: true, immediate_sweep: true, immediate_mark: true)
#     GC.compact if GC.respond_to?(:compact)
#     env_vars = {
#       'RUBY_GC_HEAP_OLDOBJECT_LIMIT_FACTOR' => '0.8',
#       'RUBY_GC_MALLOC_LIMIT' => '16_000_000',
#       'RUBY_GC_OLDMALLOC_LIMIT' => '32_000_000',
#       'SIDEKIQ_TEMP_INSTANCE' => '1'
#     }.map { |k,v| "#{k}=#{v}" }.join(' ')
#     # Distributed lock to prevent concurrent launches
#     lock = redis.set("#{REDIS_KEY_PREFIX}:lock", 1, nx: true, ex: 5)
#     return unless lock
    
#     begin
#       return if count_temp_sidekiq_instances >= MAX_INSTANCES
#       return if launch_in_progress?
      

#       mark_launch_start
#       system("#{env_vars} bundle exec sidekiq -c 20 -t 120 --tag #{TEMP_INSTANCE_TAG} &")
#       #system("SIDEKIQ_TEMP_INSTANCE=1 bundle exec sidekiq -c 7 -t 120 --tag #{TEMP_INSTANCE_TAG} &")
#     ensure
#       redis.del("#{REDIS_KEY_PREFIX}:lock")
#     end
#   end

#   # def self.launch_temp_instance
#   #   File.open(LOCK_FILE_PATH, 'w') do |f|
#   #     f.flock(File::LOCK_EX)
  
#   #     if count_temp_sidekiq_instances >= MAX_INSTANCES
#   #       Rails.logger.info "[AutoScaler] Max temp instances reached. Skipping launch."
#   #       return
#   #     end
  
#   #     Rails.logger.info "[AutoScaler] Launching new temp instance..."
#   #     system("SIDEKIQ_TEMP_INSTANCE=1 bundle exec sidekiq -c 6 -t #{INACTIVITY_TIMEOUT} &")
#   #   end
#   # end
  

#   def self.count_temp_sidekiq_instances
#     # Cross-platform compatible command
#     ps_command = RUBY_PLATFORM.match?(/linux|darwin/) ?
#       "ps aux" :
#       "tasklist /fo csv /nh"  # Windows alternative
#     count = `#{ps_command}`.lines.count { |line| line.include?('sidekiq') && line.include?('temp-instance') }
#     count
#   end

#   # def self.current_temp_instance_count
#   #   Sidekiq::ProcessSet.new.to_a.count { |p| p['tag'].to_s == TEMP_INSTANCE_TAG }
#   # end

#   def self.should_scale?
#     return false if count_temp_sidekiq_instances >= MAX_INSTANCES
#     used_mem = `free -m | awk '/Mem:/ {print $3}'`.to_f
#     total_ram = `free -m | awk '/Mem:/ {print $2}'`.to_f
#     ram_used_percent = ((used_mem / total_ram) * 100).round(2)
#     # total_ram = `free -m | awk '/Mem:/ {print $2}'`.to_f
#     # ram_used_percent = (mem.mb / total_ram) * 100
#     return false if ram_used_percent >= 90
#     # Check if all instances have >6 busy threads
#     busy_counts = Sidekiq::ProcessSet.new.map { |p| p['busy'].to_i }
#     busy_counts.all? { |count| count > 6 } && 
#     Sidekiq::Queue.new.size > 0
#   end

#   # def self.cleanup_temp_instances
#   #   Sidekiq::ProcessSet.new.each do |process|
#   #     next unless process['tag'].to_s == TEMP_INSTANCE_TAG

#   #     last_heartbeat = Time.at(process['heartbeat'].to_i) rescue Time.now
#   #     if (Time.now - last_heartbeat) > INACTIVITY_TIMEOUT || process['busy'].to_i == 0
#   #       Rails.logger.info "[AutoScaler] Killing idle temp instance PID #{process['pid']}"
#   #       Process.kill('TERM', process['pid'].to_i) rescue nil
#   #     end
#   #   end
#   # end
# end

# class AutoScalingMiddleware
#   def call(worker, job, queue)
#     SidekiqAutoScaler.launch_temp_instance if SidekiqAutoScaler.should_scale?
#     yield
#   # ensure
#   #   SidekiqAutoScaler.cleanup_temp_instances
#   end
# end

# Sidekiq.configure_server do |config|
#   config.server_middleware do |chain|
#     chain.add AutoScalingMiddleware
#   end
# end
