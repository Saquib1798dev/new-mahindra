# app/workers/ba_mailer_worker.rb
class BaMailerWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  # We pass only IDs + raw strings
  def perform(proc_req_id, service_provider_id, ba_email, ba_name)
    procurement_request = Request.find(proc_req_id)
    service_provider    = ServiceProvider.find(service_provider_id)
    NotificationMailer.send_email_to_ba(procurement_request, service_provider, ba_email, ba_name).deliver_now
  rescue ActiveRecord::RecordNotFound => e
      Rails.logger.error "BaMailerWorker: Record not found " \
                         "(pr: #{proc_req_id}, sp: #{service_provider_id}) " \
                         "(#{e.class}: #{e.message})"     
      raise
    end
  end
end
