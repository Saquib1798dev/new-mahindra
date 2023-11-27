module  ShipxStatus
  DB = "db"
  CACHE = "cache"
  DELAYED_JOBS = "delayed_jobs"
  XAPIAN_JOBS = "xapian"
  DEFAULT_CHECKS=[DB, CACHE, DELAYED_JOBS, XAPIAN_JOBS]

  def self.check(checks_needed=nil)
    checks_needed = DEFAULT_CHECKS unless checks_needed.present?
    rtrn = {}
    rtrn[:db] = db_check if checks_needed.include?(DB)
    rtrn[:cache] = cache_check if checks_needed.include?(CACHE)
    rtrn[:delayed_jobs] = delayed_jobs_check if checks_needed.include?(DELAYED_JOBS)
    rtrn[:xapian] = xapian_jobs_check if checks_needed.include?(XAPIAN_JOBS)
    rtrn
  end

  def self.db_check
    log_time do 
      c = ActiveRecord::Base.connection
      t = c.adapter_name
      if c.active?
        begin
          # Will not work all db. 
          c.exec_query("select 1");
          {type: t, status: "Active", message: nil }
        rescue Exception => e
          {type: t, status: "Error", message: e.message}
        end
      else
        {type: t, status: "Inactive" , message: "Database Connection is Not Available"}
      end
    end
  end

  def self.cache_check
    c = Rails.cache
    t = c.class.name.demodulize
    rtrn = {type: t}
    log_time do
      case 
      when c.is_a?(ActiveSupport::Cache::MemCacheStore)
        begin
          stats = c.stats if c.respond_to?(:stats)
          rtrn[:status] = "Active"
          rtrn[:stats] = stats if stats.present?
        rescue Exception => e
          rtrn[:status] = "Error"
          rtrn[:message] = e.message
        end
      when c.is_a?(ActiveSupport::Cache::FileStore)
        stats = {}
        stats[:cache_path] = c.instance_variable_get("@cache_path")
        rtrn[:stats] = stats if stats.present?
      when c.is_a?(ActiveSupport::Cache::MemoryStore)
        stats = {}
        stats[:max_size] = c.instance_variable_get("@max_size")
        stats[:cache_size] = c.instance_variable_get("@cache_size")
        rtrn[:stats] = stats if stats.present?
      end
      rtrn
    end
  end

  def self.delayed_jobs_check
    rtrn = {type: "Delayed::Job"}
    log_time do
      begin
        stats = Delayed::Job.where(failed_at: nil).select(["count(1) as to_be_processed_count", "min(run_at) as to_be_processed_earliest"]).first.as_json["job"]
        queue_stats = Delayed::Job.where(failed_at: nil, locked_by: nil).where("run_at < ?", DateTime.now).select([:queue, "count(1) as processable", "min(run_at) as unlocked"]).group(:queue).map{|j| {j.queue => {processable: j.processable, unlocked: j.unlocked}}}
        stats[:queue_stats] = queue_stats
        rtrn[:stats] = stats
      rescue Exception =>  e
        rtrn[:message] = "Error while getting delayed jobs stats: #{e.message}"
        # Do Nothing. We want to get as much information to user as possible even if something fails
      end
      rtrn
    end
  end

  def self.xapian_jobs_check
    rtrn = {type: "ActsAsXapian"}
    log_time do
      begin
        rtrn[:stats] = ActsAsXapian::ActsAsXapianJob.group(:model).count
      rescue Exception => e
        rtrn[:message] = "Error while gettting xapian jobs stats: #{e.message}"
      end
      rtrn
    end
  end

  def self.log_time
    start_time = Time.current.to_f
    rtrn = yield
    end_time = Time.current.to_f
    check_time = ((end_time - start_time)*1000000).round
    puts rtrn.is_a?(Hash)
    rtrn.is_a?(Hash) ? rtrn.merge!({check_time: check_time}) : [rtrn,check_time]
  end

end
 
