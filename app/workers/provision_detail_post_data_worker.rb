class ProvisionDetailPostDataWorker
  include Sidekiq::Worker

  def perform(record_id, record_class)
    #only two types of provision details will be processed by this worker
    record = nil
    case record_class
    when 'CostProvisionDetail'
      record = CostProvisionDetail.where(id: record_id).last
    when 'RevenueProvisionDetail'
      record = RevenueProvisionDetail.where(id: record_id).last
    end
    Rails.logger.info("inside the worker ProvisionDetailPostDataWorker for record obj:  #{record&.inspect}")
    return unless record
    record.post_data
  end
end
