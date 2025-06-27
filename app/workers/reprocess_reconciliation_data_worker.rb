class ReprocessReconciliationDataWorker
  include Sidekiq::Worker

  def perform(reconciliation_id)
    reconciliation = Reconciliation.find_by(id: reconciliation_id)
    return unless reconciliation

    reconciliation.reprocess_data
  end
end
