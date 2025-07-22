# frozen_string_literal: true
#
# Dynamic Sidekiq autoscaler
# Spawns temp workers (tag temp-instance-TIMESTAMP) when
#   • ≥90 % of baseline threads busy
#   • default queue latency > 10 s
#   • RAM usage < 85 %
#   • Redis still has spare client slots
#
require 'sidekiq/api'
require 'redis'
require 'logger'
require 'fileutils'

class SidekiqAutoScaler
  # ----------------- tunables -----------------
  TEMP_TAG            = 'temp-instance'
  BASE_CONCURRENCY    = ENV.fetch('SIDEKIQ_TEMP_THREADS', 20).to_i
  #REDIS_BUFFER        = 200      # connections to keep free
  RAM_CEILING_PCT     = 85       # do not spawn if RAM ≥ this %
  LATENCY_THRESHOLD   = 10       # seconds
  BUSY_THRESHOLD_PCT  = 90       # threads busy %
  LAUNCH_COOLDOWN_SEC = 30       # seconds between spawns
  REDIS_PREFIX        = 'sidekiq_scaler'
  LD_PRELOAD_JEMALLOC = '/usr/lib/x86_64-linux-gnu/libjemalloc.so.2'
  RESERVE_PCT = 0.05 
  # ----------------- derived paths ------------
  APP_ROOT  = Rails.root.to_s
  YML_CONF  = File.join(APP_ROOT, 'config', 'sidekiq_autoscaling.yml')
  BUNDLE_BIN = '/home/shipx/.rbenv/shims/bundle'
  LOG_FILE  = File.join(APP_ROOT, 'log', 'sidekiq_temp.log')

  class << self
    # ------------- helpers --------------------
# ------------- helpers --------------------
    def redis
      @redis ||= Redis.current
    end

    def in_temp?
      ENV['SIDEKIQ_TEMP_INSTANCE'] == '1'
    end

    def inline_mode?
      defined?(Sidekiq::Testing) && Sidekiq::Testing.inline?
    end

    def logger
      defined?(Rails) ? Rails.logger : (@logger ||= Logger.new($stdout))
    end

    # ------------- capacity -------------------
    def redis_headroom_threads
      max  = redis.config('GET', 'maxclients')[1].to_i
      curr = redis.info('clients')['connected_clients'].to_i

      reserve = (max * RESERVE_PCT).floor  # dynamic buffer
      free    = [max - curr - reserve, 0].max

      pool = BASE_CONCURRENCY + 5
      (free / pool) * BASE_CONCURRENCY
    rescue StandardError
      0
    end

    def ram_headroom_threads
      m = `free -m`.match(/Mem:\s+(\d+)\s+(\d+)/)
      return 0 unless m

      used, total = m[1, 2].map(&:to_f)
      return 0 if (used / total) * 100 >= RAM_CEILING_PCT

      free_mb = total * (RAM_CEILING_PCT / 100.0) - used
      (free_mb / 2).floor
    rescue StandardError
      0
    end

    def max_extra_processes
      ([redis_headroom_threads, ram_headroom_threads].min / BASE_CONCURRENCY).floor
    end

    # ------------- live-load checks -----------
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

    # ------------- decision -------------------
    def should_scale?
      return false if inline_mode? || in_temp?
      saturated? && backlog? && temp_count < max_extra_processes
    end

    # ------------- spawn ----------------------
    def spawn_temp
      return unless should_scale?

      # 5-second redis lock to avoid races
      return unless redis.set("#{REDIS_PREFIX}:lock", 1, nx: true, ex: 5)
      return if redis.exists?("#{REDIS_PREFIX}:launching")

      redis.setex("#{REDIS_PREFIX}:launching", LAUNCH_COOLDOWN_SEC, 1)

      env = {
        'SIDEKIQ_TEMP_INSTANCE' => '1',
        'RAILS_ENV'             => Rails.env,
        'LD_PRELOAD'            => LD_PRELOAD_JEMALLOC
      }.map { |k, v| "#{k}=#{v}" }.join(' ')

      tag = "#{TEMP_TAG}-#{Time.now.to_i}"
      FileUtils.touch(LOG_FILE) rescue nil # ensure log file exists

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

# ------------ middleware hook ------------
class AutoScalingMiddleware
  def call(*)
    SidekiqAutoScaler.spawn_temp if SidekiqAutoScaler.should_scale?
    yield
  end
end

Sidekiq.configure_server do |cfg|
  cfg.server_middleware { |chain| chain.add AutoScalingMiddleware }
end
