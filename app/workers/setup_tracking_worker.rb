# app/workers/setup_tracking_worker.rb
class SetupTrackingWorker
  include Sidekiq::Worker
  sidekiq_options queue: :tracking, retry: 7, backtrace: true

  # Prefer epoch for time; use find_by for tolerance
  def perform(task_class, sub_trackable_id, sub_trackable_type, dispatch_time, tracking_rule_id)
    Rails.logger.info("SetupTrackingWorker start: #{sub_trackable_type}(#{sub_trackable_id})")

    sub_trackable = sub_trackable_type.constantize.find_by(id: sub_trackable_id)
    unless sub_trackable
      Rails.logger.warn("SetupTrackingWorker: missing #{sub_trackable_type}(#{sub_trackable_id})")
      return
    end

    tracking_rule = Ct::TrackingRule.find_by(id: tracking_rule_id)
    dispatched_at =Time.zone.parse(dispatch_time)

    task_klass = task_class.constantize
    task_klass.setup_tracking(sub_trackable, dispatched_at, tracking_rule)

    Rails.logger.info("SetupTrackingWorker done: #{sub_trackable_type}(#{sub_trackable_id})")
  end
end
