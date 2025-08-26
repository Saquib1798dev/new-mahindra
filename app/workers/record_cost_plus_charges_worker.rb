# app/workers/record_cost_plus_charges_worker.rb
class RecordCostPlusChargesWorker
  include Sidekiq::Worker
  sidekiq_options queue: :default, retry: 7

  def perform(record_id, record_class)
    klass  = record_class.constantize
    record = klass.find_by(id: record_id)
    return unless record && record.respond_to?(:record_cost_plus_charges)

    retry_on_deadlock do
      # Keep the critical section small; do the final write under lock
      record.with_lock do
        record.record_cost_plus_charges
      end
    end
  end

  private

  def retry_on_deadlock(max_attempts: 3)
    attempts = 0
    begin
      yield
    rescue ActiveRecord::StatementInvalid => e
      if e.message.include?("Deadlock found") && (attempts += 1) < max_attempts
        sleep(0.05) # tiny backoff
        retry
      else
        raise
      end
    end
  end
end
