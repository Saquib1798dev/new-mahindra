class TriggerConsentRequestWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(document_class, document_id, consent_required = true)
    document = document_class.constantize.find_by(id: document_id)
    return unless document

    document.trigger_consent_request(consent_required)
  end
end
