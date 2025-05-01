class SidekiqJobLogger
  def call(worker, job, queue)
    yield
    store_success(job)
  end

  private

  def store_success(job)
    redis.lpush('completed_jobs', job.to_json)
    redis.ltrim('completed_jobs', 0, 999)
  end
end