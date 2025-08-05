class RecordCostPlusChargesWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(record_id, record_class)
    record = record_class.constantize.find_by(id: record_id)
    return unless record && record.respond_to?(:record_cost_plus_charges)

    record.record_cost_plus_charges
  end
end
