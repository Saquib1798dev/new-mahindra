class LrUpdateWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(lr_id, user_id, manifest_id)
    lr = Lr.find_by(id: lr_id)
    user = User.find_by(id: user_id)
    manifest = Manifest.find_by(id: manifest_id)

    return unless lr && user && manifest

    GatiTrackingIntegration.new.lr_update(lr, user, manifest)
  end
end
