class ProvisionDetailPostDataWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'provisionpost'

  def perform(record_id, record_class)
    Rails.logger.info("[ProvisionDetailPostDataWorker] Triggered with ID=#{record_id}, Class=#{record_class}")

    # Convert to string defensively
    # record_class = record_class.to_s

    record = ProvisionDetail.where(id: record_id).last

    # record = case record_class
    #          when 'CostProvisionDetail'
    #            Rails.logger.info("[ProvisionDetailPostDataWorker] Fetching CostProvisionDetail with ID=#{record_id}")
    #            CostProvisionDetail.where(id: record_id).last
    #          when 'RevenueProvisionDetail'
    #            Rails.logger.info("[ProvisionDetailPostDataWorker] Fetching RevenueProvisionDetail with ID=#{record_id}")
    #            RevenueProvisionDetail.where(id: record_id).last
    #          else
    #            Rails.logger.warn("[ProvisionDetailPostDataWorker] Unknown record class: #{record_class}")
    #            nil
    #          end

    if record.nil?
      Rails.logger.warn("[ProvisionDetailPostDataWorker] Record not found for class=#{record_class}, ID=#{record_id}")
      return
    end

    Rails.logger.info("[ProvisionDetailPostDataWorker] Record found: #{record.inspect}")

    if record.respond_to?(:post_data)
      Rails.logger.info("[ProvisionDetailPostDataWorker] Calling post_data on #{record_class} ID=#{record_id}")
      record.post_data
    else
      Rails.logger.error("[ProvisionDetailPostDataWorker] Record does not respond to post_data: #{record.class.name}")
    end
  rescue => e
    Rails.logger.error("[ProvisionDetailPostDataWorker] Exception occurred: #{e.message}")
    Rails.logger.error(e.backtrace.join("\n"))
    raise
  end
end
