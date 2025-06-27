# app/workers/invoke_api_worker.rb
class InvokeApiWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'  # Or use :api, :events, etc.

  def perform(record_class,  company_id, event)
    Rails.logger.info("InvokeApiWorker started for #{record_class} and Company(#{company_id})")

    record = record_class.constantize
    if record
      record.new.invoke_api(company_id, event)
      Rails.logger.info("InvokeApiWorker completed for #{record_class} Company(#{company_id})")
    else
      Rails.logger.warn("InvokeApiWorker: #{record_class} not found")
    end
  end
end
