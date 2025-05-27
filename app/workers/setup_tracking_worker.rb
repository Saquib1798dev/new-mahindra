# app/workers/setup_tracking_worker.rb
class SetupTrackingWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'  # Change to :tracking or custom if needed

  def perform(task_class, sub_trackable_id, sub_trackable_type, dispatch_time, tracking_rule)
    Rails.logger.info("▶ SetupTrackingWorker started for #{sub_trackable_type}(#{sub_trackable_id})")

    sub_trackable = sub_trackable_type.constantize.find_by(id: sub_trackable_id)
    if sub_trackable
      task_class.constantize.setup_tracking(sub_trackable, Time.zone.parse(dispatch_time), tracking_rule)
      Rails.logger.info("✅ SetupTrackingWorker completed for #{sub_trackable_type}(#{sub_trackable_id})")
    else
      Rails.logger.warn("⚠ SetupTrackingWorker: #{sub_trackable_type}(#{sub_trackable_id}) not found")
    end
  end
end
