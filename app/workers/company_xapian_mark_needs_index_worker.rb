class CompanyXapianMarkNeedsIndexWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(company_id)
    company = Company.find_by(id: company_id)
    return unless company

    company.xapian_mark_needs_index
  end
end
