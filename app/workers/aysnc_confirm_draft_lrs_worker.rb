aysnc_confirm_draft_lrs
class AsyncConfirmDraftLrsWorker
  include Sidekiq::Worker

  def perform(manifest_id, ids, params)
    manifest = Manifest.find_by(manifest_id)

    manifest.aysnc_confirm_draft_lrs(ids, params)
  end
end