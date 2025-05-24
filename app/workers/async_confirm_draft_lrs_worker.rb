class AsyncConfirmDraftLrsWorker
  include Sidekiq::Worker

  def perform(manifest_id, ids, params)
    manifest = Manifest.find_by(id: manifest_id)
    Rails.logger.info("Inside---AsyncConfirmDraftLrsWorker---")
    manifest.aysnc_confirm_draft_lrs(ids, params)
  end
end