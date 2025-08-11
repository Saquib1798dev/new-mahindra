class AsyncConfirmDraftLrsWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(manifest_id, ids, params)
    params = params.with_indifferent_access if params.is_a?(Hash)
    manifest = Manifest.find_by(id: manifest_id)
    Rails.logger.info("Inside---AsyncConfirmDraftLrsWorker---")
    manifest.aysnc_confirm_draft_lrs(ids, params.with_indifferent_access)
  end
end