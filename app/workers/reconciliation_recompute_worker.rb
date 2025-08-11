class ReconciliationRecomputeWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'addnl'

  def perform(reconciliation_id)
    reconciliation = Reconciliation.find_by(id: reconciliation_id)
    return unless reconciliation

    reconciliation.recompute!
  end
end
