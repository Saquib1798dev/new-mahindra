class NotificationMailerSendAdvancedReportWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'addnl'

  def perform(scheduled_pulse_id)
    pulse = ScheduledPulse.find_by(id: scheduled_pulse_id)
    NotificationMailer.send_advanced_report(pulse).deliver_now if pulse
  end
end
