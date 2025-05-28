# app/workers/invoke_api_worker.rb
class InvokeApiWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'  # Or use :api, :events, etc.

  def perform(record_class, record_id, company_id, event)
    Rails.logger.info("▶ InvokeApiWorker started for #{record_class}(#{record_id}) and Company(#{company_id})")

    record = record_class.constantize.find_by(id: record_id)
    if record
      record.invoke_api(company_id, event)
      Rails.logger.info("✅ InvokeApiWorker completed for #{record_class}(#{record_id}) Company(#{company_id})")
    else
      Rails.logger.warn("⚠ InvokeApiWorker: #{record_class}(#{record_id}) not found")
    end
  end
end
