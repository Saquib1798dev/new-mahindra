# app/workers/generate_pdf_send_mail_worker.rb
class GeneratePdfSendMailChallanWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'custom_mail'

  def perform(obj_class, obj_id, email_ids, company_id, user_id)
    obj = obj_class.constantize.find_by(id: obj_id)
    return unless obj # gracefully exit if object not found

    user = User.find_by(id: user_id)
    company = Company.find_by(id: company_id)
    return unless user && company
    obj.generate_pdf_and_send_email(email_ids, company, user)
  end
end
