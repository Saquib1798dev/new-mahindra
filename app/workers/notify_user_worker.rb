class NotifyUserWorker
  include Sidekiq::Worker
  sidekiq_options queue: :default

  def perform(dispatch_json, response_body)
    notify_user(dispatch_json, response_body)
  end

  private

  def notify_user(request_json, response_json)
    emails = GatiTrackingIntegration.users_to_mail
    return unless emails.present?
    content = "<br/>GATI Request: <br/>#{request_json} <br/><br/> Response: <br/>#{response_json} <br/>"
    NotificationMailer.send_later(:mail_with_attachments, ShipxCustomer.try(:first).try(:company), emails, "GATI : LR creation Request & Response", content, [])
  end
end
