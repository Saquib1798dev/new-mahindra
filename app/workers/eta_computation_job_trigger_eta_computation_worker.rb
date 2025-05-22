class EtaComputationJobTriggerEtaComputationWorker
  include Sidekiq::Worker

  def perform(id)
    job = EtaComputationJob.find_by(id: id)
    job&.trigger_eta_computation
  end
end
