class SidekiqJobLogger
  def call(worker, job, queue)
    yield
    store_success(job)
  end

  private

  def store_success(job)
    redis = if Rails.env.production?
      Redis.new(
        url: "rediss://:j9eJ2NIw3rkmUJcxQ14s3mm5oHlsFfsvNAzCaIwstWQ=@Logifreight-Prod.redis.cache.windows.net:6380"
      )
    elsif Rails.env == 'testing'
      Redis.new(
        url: "rediss://:3L5o01lxbtljFLWgMMjjt6OEqmak3mClOAzCaPArfAc=@logifreight.redis.cache.windows.net:6380/1"
      )
    else
      Redis.new
    end
    redis.lpush('completed_jobs', job.to_json)
    redis.ltrim('completed_jobs', 0, 9999)
  end
end