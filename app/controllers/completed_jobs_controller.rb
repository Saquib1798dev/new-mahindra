class CompletedJobsController < ApplicationController
  def index
    
    if Rails.env.production?
      redis = Redis.new(
        url: "rediss://:j9eJ2NIw3rkmUJcxQ14s3mm5oHlsFfsvNAzCaIwstWQ=@Logifreight-Prod.redis.cache.windows.net:6380"
      )
    elsif Rails.env == 'testing'
      redis = Redis.new(
        url: "rediss://:3L5o01lxbtljFLWgMMjjt6OEqmak3mClOAzCaPArfAc=@logifreight.redis.cache.windows.net:6380/1"
        )
    else
      redis = Redis.new
    end

    completed_raw = redis.lrange('completed_jobs', 0, -1)
    all_completed_jobs = completed_raw.map { |j| JSON.parse(j) }

    retry_set = Sidekiq::RetrySet.new

    retrying_jobs = retry_set.map do |job|
      {
        jid: job.jid,
        class: job['class'],
        args: job['args'],
        failed_at: Time.at(job['failed_at']),
        error_message: job['error_message'],
        error_class: job['error_class'],
        retry_count: job['retry_count'],
        queue: job.queue
      }
    end

    if params[:search].present?
      search_term = params[:search]

      @jobs = all_completed_jobs.select do |job|
        job=job.with_indifferent_access
        job['args'].to_s.include?(search_term) || job['class'].to_s.include?(search_term)
      end
      @failed_jobs = retrying_jobs.select do |job|
        job=job.with_indifferent_access
        job['args'].to_s.include?(search_term) || job['class'].to_s.include?(search_term)
      end
    else
      @jobs = []
      @failed_jobs = []
    end
  end
end

