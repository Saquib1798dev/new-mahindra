# frozen_string_literal: true
#
# Dynamic Sidekiq autoscaler – temp-worker counter version (Ruby 2.4)
#
require 'sidekiq/api'
require 'redis'
require 'logger'
require 'fileutils'

class SidekiqAutoScaler
  # -------- tunables --------------------------------------------------
  TEMP_TAG            = 'temp-instance'.freeze
  BASE_CONCURRENCY    = ENV.fetch('SIDEKIQ_TEMP_THREADS', 20).to_i
  RAM_CEILING_PCT     = 85
  LATENCY_THRESHOLD   = 5
  BUSY_THRESHOLD_PCT  = 90
  LAUNCH_COOLDOWN_SEC = 30
  REDIS_PREFIX        = 'sidekiq_scaler'.freeze
  RESERVE_PCT         = 0.05
  MAX_TEMP_PROCS      = 4            # hard cap (optional)

  # -------- derived paths ---------------------------------------------
  APP_ROOT   = Rails.root.to_s
  YML_CONF   = File.join(APP_ROOT, 'config','sidekiq', 'sidekiq_autoscaling.yml')
  BUNDLE_BIN = ENV['BUNDLE_BIN'] || `which bundle`.strip
  LOG_FILE   = File.join(APP_ROOT, 'log', 'sidekiq_temp.log')

  class << self
    # -------- helpers -------------------------------------------------
    def redis
      @redis ||= Redis.current
    end

    def in_temp?
      ENV['SIDEKIQ_TEMP_INSTANCE'] == '1'
    end

    def temp_index
      (ENV['SIDEKIQ_TEMP_INDEX'] || 0).to_i
    end

    def inline_mode?
      defined?(Sidekiq::Testing) && Sidekiq::Testing.inline?
    end

    def logger
      @logger ||= Logger.new(File.join(APP_ROOT, 'log', 'autoscaler_debug.log'))
    end

    # -------- capacity -----------------------------------------------
    def redis_headroom_threads
      max  = redis.config('GET', 'maxclients')[1].to_i
      curr = redis.info('clients')['connected_clients'].to_i
      reserve = (max * RESERVE_PCT).floor
      free    = [max - curr - reserve, 0].max
      pool    = BASE_CONCURRENCY + 5
      (free / pool) * BASE_CONCURRENCY
    rescue StandardError
      0
    end

    def ram_headroom_threads
      out = `free -m`
      m   = out.match(/Mem:\s+(\d+)\s+(\d+)/) ||            # standard layout
            out.match(/Mem:\s+total\s+used.*\n\s*(\d+)\s+(\d+)/)
      return 0 unless m

      total, used = m[1, 2].map(&:to_f)      # ← fixed order
      return 0 if (used / total) * 100 >= RAM_CEILING_PCT

      free_mb = total * (RAM_CEILING_PCT / 100.0) - used
      (free_mb / 2).floor
    rescue StandardError
      0
    end


    def max_extra_processes
      ([redis_headroom_threads, ram_headroom_threads].min / BASE_CONCURRENCY).floor
    end

    # -------- live-load checks ---------------------------------------
    def saturated?
      ps    = Sidekiq::ProcessSet.new
      busy  = ps.sum { |p| p['busy'].to_i }
      total = ps.sum { |p| p['concurrency'].to_i }
      total.positive? && busy.to_f / total >= BUSY_THRESHOLD_PCT / 100.0
    end

    def backlog?
      Sidekiq::Queue.new.latency > LATENCY_THRESHOLD
    end

    def temp_count
      Sidekiq::ProcessSet.new.count { |p| p['tag']&.start_with?(TEMP_TAG) }
    end

    def should_scale?
      return false if inline_mode? || in_temp?
      return false if temp_count >= MAX_TEMP_PROCS
      saturated? && backlog? && temp_count < max_extra_processes
    end

    # -------- spawn ---------------------------------------------------
    def spawn_temp
      return unless should_scale?
      return unless redis.set("#{REDIS_PREFIX}:lock", 1, nx: true, ex: 5)
      return if redis.exists?("#{REDIS_PREFIX}:launching")

      redis.setex("#{REDIS_PREFIX}:launching", LAUNCH_COOLDOWN_SEC, 1)

      # incremental id for this burst worker
      instance_no = redis.incr("#{REDIS_PREFIX}:temp_counter")

      # optional GC compact for baseline before forking
      GC.start(full_mark: true, immediate_sweep: true, immediate_mark: true)
      GC.compact if GC.respond_to?(:compact)

      env = {
        'SIDEKIQ_TEMP_INSTANCE' => '1',
        'SIDEKIQ_TEMP_INDEX'    => instance_no.to_s,
        'RAILS_ENV'             => Rails.env
      }.map { |k, v| "#{k}=#{v}" }.join(' ')

      tag = "#{TEMP_TAG}-#{instance_no}-#{Time.now.to_i}"
      FileUtils.touch(LOG_FILE) rescue nil

      cmd = <<~BASH.squish
        cd #{APP_ROOT} &&
        #{env} #{BUNDLE_BIN} exec sidekiq \
          -C #{YML_CONF} \
          -c #{BASE_CONCURRENCY} \
          -t 120 \
          --tag #{tag} >> #{LOG_FILE} 2>&1 &
      BASH

      logger.info("[Scaler] Spawn: #{cmd}")
      system(cmd)
    ensure
      redis.del("#{REDIS_PREFIX}:lock")
    end
  end
end

# Reset the counter each baseline boot
# Reset the counter only when this process **is** the Sidekiq server.
# If Redis is momentarily unreachable we swallow the error so Rails can finish booting.
if defined?(Sidekiq) && Sidekiq.server?
  begin
    SidekiqAutoScaler.redis.del("#{SidekiqAutoScaler::REDIS_PREFIX}:temp_counter")
  rescue Redis::BaseConnectionError => e
    Sidekiq.logger.warn("[AutoScaler] Redis unavailable during boot: #{e.class} #{e.message}") if defined?(Sidekiq)
  end
end

# -------- middleware hook --------------------------------------------
class AutoScalingMiddleware
  def call(*)
    SidekiqAutoScaler.spawn_temp if SidekiqAutoScaler.should_scale?
    yield
  end
end

Sidekiq.configure_server do |config|
  config.server_middleware { |chain| chain.add AutoScalingMiddleware }
end
