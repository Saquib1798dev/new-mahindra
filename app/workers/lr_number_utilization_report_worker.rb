class LrNumberUtilizationReportWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(lr_range_id, company_id, lr_range_params)
    lr_range = LrRange.find(lr_range_id)
    company = Company.find(company_id)

    lr_range.generate_lr_number_utilization_report_csv(company, lr_range_params)
  end
end
