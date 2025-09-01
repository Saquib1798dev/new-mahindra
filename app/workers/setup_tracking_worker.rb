# app/workers/setup_tracking_worker.rb
class SetupTrackingWorker
  include Sidekiq::Worker
  sidekiq_options queue: :tracking, retry: 7, backtrace: true

  # Prefer epoch for time; use find_by for tolerance
  def perform(task_class, sub_trackable_id, sub_trackable_type, dispatch_time, tracking_rule_id)
    begin 
      sub_trackable = sub_trackable_type.constantize.find(sub_trackable_id)
    rescue ActiveRecord::RecordNotFound => e
      Rails.logger.error "SetupTrackingWorker: Not found sub_trackable ID=#{sub_trackable_id} Type=#{sub_trackable_type} (#{e.class}: #{e.message})"
      raise
    end 
    begin
      tracking_rule = Ct::TrackingRule.find(tracking_rule_id)
    rescue ActiveRecord::RecordNotFound => e
      Rails.logger.error "SetupTrackingWorker: Not found tracking_rule ID=#{tracking_rule_id} (#{e.class}: #{e.message})"
      raise
    end
    task_klass = task_class.constantize
    dispatched_at =Time.zone.parse(dispatch_time)
    task_klass.setup_tracking(sub_trackable, dispatched_at, tracking_rule)
  end
end
