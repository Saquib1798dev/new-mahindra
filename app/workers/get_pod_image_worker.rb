class GetPodImageWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(company_id, company_class_name, lr_id, lr_class_name)
    lr = lr_class_name.constantize.find_by(id: lr_id)
    company = company_class_name.constantize.find_by(id: company_id)

    return unless lr && company

    company.get_pod_image(lr)
  end
end
