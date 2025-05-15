# app/workers/generate_consignment_pdf_worker.rb
class GeneratePdfSendMailConsignmentWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'custom_mail'

  def perform(consignment_id, email_ids, company_id, user_id, print_format_name, base_template = nil)
    consignment = Consignment.find_by(id: consignment_id)
    return unless consignment

    company = Company.find_by(id: company_id)
    user = User.find_by(id: user_id)
    return unless company && user

    consignment.generate_pdf_and_send_email(
      email_ids,
      company,
      user,
      base_template,
      print_format_name
    )
  end
end
