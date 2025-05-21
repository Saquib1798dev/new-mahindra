# app/workers/provision_retrigger_worker.rb
class ProvisionRetriggerWorker
  include Sidekiq::Worker

  def perform(provision_detail_id)
    provision = ProvisionDetail.find_by(id: provision_detail_id)
    provision&.retrigger!
  end
end
