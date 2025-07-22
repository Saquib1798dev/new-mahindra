# app/workers/generate_lrs_pdf_mail_worker.rb
class GenerateLrsPdfMailWorker
  include Sidekiq::Worker
  sidekiq_options queue: :mailers        # use :default if you don't separate queues

  # JSON-safe arguments only
  # email_ids → array of strings
  def perform(challan_id, email_ids, company_id, user_id)
    challan  = Challan.find_by(id: challan_id)
    company  = Company.find_by(id: company_id)
    user     = User.find_by(id: user_id)

    unless challan && company && user
      Rails.logger.warn(
        "GenerateLrsPdfMailWorker: missing record " \
        "(challan: #{challan_id}, company: #{company_id}, user: #{user_id})"
      )
      return
    end

    # Ensure array of strings
    safe_emails = Array(email_ids).map(&:to_s)

    challan.generate_pdf_and_send_all_lrs_email(safe_emails, company, user)
  end
end
