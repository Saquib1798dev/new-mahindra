# app/workers/ba_mailer_worker.rb
class BaMailerWorker
  include Sidekiq::Worker
  sidekiq_options queue: :mailers     # use your mailers queue if you have one

  # We pass only IDs + raw strings
  def perform(proc_req_id, service_provider_id, ba_email, ba_name)
    procurement_request = ProcurementRequest.find_by(id: proc_req_id)
    service_provider    = ServiceProvider.find_by(id: service_provider_id)

    unless procurement_request && service_provider
      Rails.logger.warn "BaMailerWorker: missing records " \
                        "(pr: #{proc_req_id}, sp: #{service_provider_id})"
      return
    end

    NotificationMailer.send_email_to_ba(procurement_request, service_provider, ba_email, ba_name).deliver_now
  end
end
