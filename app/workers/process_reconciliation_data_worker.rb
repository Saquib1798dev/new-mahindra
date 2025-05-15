class ProcessReconciliationDataWorker
  include Sidekiq::Worker

  def perform(reconciliation_id)
    reconciliation = Reconciliation.find_by(id: reconciliation_id)
    return unless reconciliation

    reconciliation.process_data
  end
end
