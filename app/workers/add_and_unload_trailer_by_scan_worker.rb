class AddAndUnloadTrailerByScanWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(manifest_class, manifest_id, lr_id, user_id, package_label = '', scan_mode = 'all')
    manifest = manifest_class.constantize.find_by(id: manifest_id)
    lr = Lr.find_by(id: lr_id)
    user = User.find_by(id: user_id)

    return unless manifest && lr && user

    manifest.add_and_unload_trailer_by_scan(lr, user, package_label, scan_mode)
  end
end
