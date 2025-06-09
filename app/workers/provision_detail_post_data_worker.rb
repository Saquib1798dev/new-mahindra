class ProvisionDetailPostDataWorker
  include Sidekiq::Worker

  def perform(record_id, record_class)
    Rails.logger.info("ProvisionDetailPostDataWorker triggered with ID=#{record_id}, class=#{record_class}")

    record =
      case record_class
      when 'CostProvisionDetail'
        CostProvisionDetail.find_by(id: record_id)
      when 'RevenueProvisionDetail'
        RevenueProvisionDetail.find_by(id: record_id)
      else
        Rails.logger.warn("Unknown record class: #{record_class}")
        nil
      end

    Rails.logger.info("Fetched record: #{record.inspect}")

    return unless record

    if record.respond_to?(:post_data)
      record.post_data
    else
      Rails.logger.error("Record does not respond to post_data")
    end
  end
end
